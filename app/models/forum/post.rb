class Forum::Post < ApplicationRecord
  include Moderatable
  include UsesUploadedImages

  PER_PAGE = 40
  MAX_LENGTH = 100_000
  LINK = %r{https?://|www\.}i

  self.moderation_label_key = :forum_post

  AWAITING_CHECK_STATUSES = %i[unclassified unchecked_presume_unsafe].freeze

  # Keep search_vector out of every query, because Postgres updates it itself and it is as large as the post.
  self.ignored_columns += %w[search_vector]

  # Leave out counter_cache, because posts_count counts only the posts everyone sees, and Forum::Thread::UpdateCounts sets it.
  belongs_to :thread, class_name: "Forum::Thread"
  belongs_to :user
  belongs_to :reply_to_post, class_name: "Forum::Post", optional: true

  has_many :revisions, -> { order(:number) }, class_name: "Forum::PostRevision", inverse_of: :post, dependent: :destroy
  has_many :likes, class_name: "Forum::Like", dependent: :destroy
  has_many :notifications, class_name: "User::Notification", as: :moderated_content, dependent: :destroy

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :shown, -> { not_deleted.where.not(moderation_status: %i[rejected author_disabled]) }
  scope :shown_to_others, -> { not_deleted.where(shown_to_others_sql) }
  scope :listed_for, ->(user) { where(listed_for_sql(user)) }
  scope :visible_to, ->(user) { where(thread_id: Forum::Thread.visible_to(user).select(:id)).listed_for(user) }

  def self.shown_to_others_sql(posts = "forum_posts")
    visible = Moderatable::VISIBLE_STATUSES.map { |status| moderation_statuses[status] }
    sanitize_sql_array([<<~SQL.squish, visible, User.moderation_statuses[:purgatory]])
      #{posts}.moderation_status IN (?) AND NOT EXISTS (
        SELECT 1 FROM users WHERE users.id = #{posts}.user_id AND users.moderation_status = ?
      )
    SQL
  end

  def self.listed_for_sql(user)
    hidden = Forum.moderator?(user) ? %i[author_disabled] : [*AWAITING_CHECK_STATUSES, :author_disabled]
    hidden_values = hidden.map { |status| moderation_statuses[status] }
    listed = sanitize_sql_array(["forum_posts.number = 1 OR forum_posts.moderation_status NOT IN (?)", hidden_values])
    return "(#{listed})" if user.nil? || Forum.moderator?(user)

    sanitize_sql_array(["((#{listed}) OR forum_posts.user_id = ?)", user.id])
  end

  def self.everyone_sees_counts(thread_id)
    count, last = listed_for(nil).where(thread_id:).pick(Arel.sql("COUNT(*)"), Arel.sql("COALESCE(MAX(forum_posts.number), 0)"))
    { posts_count: count, last_visible_post_number: last }
  end

  def self.moderation_unreadable_by(moderator)
    hidden = Forum::Category.all - Forum::Category.visible_to(moderator)
    return nil if hidden.empty?

    where(thread_id: Forum::Thread.where(category: hidden).select(:id))
  end

  def self.readable_by_sql(user)
    return listed_for_sql(user) if Forum.moderator?(user)
    return shown_to_others_sql if user.nil?

    sanitize_sql_array(["((#{shown_to_others_sql}) OR forum_posts.user_id = ?)", user.id])
  end

  validates :content_markdown, presence: true, length: { maximum: MAX_LENGTH }

  before_save :render_content_html, if: :content_markdown_changed?
  uploaded_images_in :content_markdown

  # Use update_column, so updated_at stays the same and the post doesn't look edited.
  def render_content_html! = update_column(:content_html, Markdown::ParseForForum.(content_markdown))

  def copy_remote_images_later
    return unless content_markdown.match?(/!\[|<img/i)

    Forum::Post::CopyRemoteImages.defer(self)
  end

  def fetch_link_titles_later
    return unless content_markdown.match?(LINK)

    LinkTitle::FetchForContent.defer(self)
  end

  # Include the revisions, because an image edited out of a post still shows in its edit history.
  def uploaded_images_markdown = [content_markdown, *revisions.pluck(:content_markdown)].join("\n")

  def deleted? = deleted_at.present?
  def author?(user) = user.present? && user.id == user_id
  def shown_to_others? = !deleted? && moderation_visibility_for(nil) == Moderatable::VISIBLE

  def content_visible_to?(user)
    thread.visible_to?(user) && !deleted? && moderation_visibility_for(user) == Moderatable::VISIBLE
  end

  def editable_by?(user)
    (author?(user) || Forum.moderator?(user)) && !deleted? && !moderation_flagged? && thread.accepts_edits_from?(user)
  end

  def deletable_by?(user) = (author?(user) || Forum.moderator?(user)) && !deleted?

  def deletes_thread? = number == 1 && thread.deleted_with_opening_post?

  def settle_moderation_items! = Moderation::CloseItemsAboutDeletedContent.([self])

  # Keep this rule the same as the SQL in Forum::Post.listed_for_sql.
  def listed_for?(viewer)
    return true if number == 1 || author?(viewer)
    return false if moderation_author_disabled?
    return true if Forum.moderator?(viewer)

    !moderation_status.to_sym.in?(AWAITING_CHECK_STATUSES)
  end

  def resolution? = thread.resolution_post_id == id

  def moderation_reject_consequence
    return :deleted unless number == 1

    deletes_thread? ? :thread_deleted : :opening_post_cleared
  end

  def moderation_author = user
  def moderation_type = number == 1 ? :forum_thread : :forum_reply
  def moderation_url = Exercism::Routes.forum_thread_post_url(thread.slug, thread, number)
  def moderation_thread_title = thread.title
  def moderation_context = I18n.t("moderation.contexts.forum_post", title: thread.title_text)
  def moderation_replying_to = reply_to_post&.content_markdown

  def moderation_status_changed!
    return Forum::Post::Delete.(self, actor: moderation_actor) if moderation_rejected?

    Forum::Thread::UpdateVisibility.(thread)
    Forum::Thread::UpdateCounts.(thread)
    self.class.award_discourser_badge_later(user, context: self)
  end

  def self.moderation_author_status_changed!(user, from:)
    statuses = [from.to_s, user.moderation_status.to_s]
    return unless statuses.intersect?(%w[purgatory disabled])

    Forum::Thread::UpdateVisibilities.(Forum::Thread.started_or_replied_to_by(user))
    disabled = statuses.include?("disabled")

    Forum::Thread.where(id: where(user_id: user.id).select(:thread_id)).find_each do |thread|
      disabled ? Forum::Thread::UpdateCounts.defer(thread) : thread.update_posters_later
    end

    award_discourser_badge_later(user) unless user.in_purgatory? || user.disabled?
  end

  # Queue the job after the commit, so it sees the post's new status as others do.
  def self.award_discourser_badge_later(user, context: nil)
    ActiveRecord.after_all_transactions_commit do
      AwardBadgeJob.perform_later(user, :discourser, context:)
    end
  end

  private
  # Keep HTML that was set with the markdown, because Forum::Post::Create renders it before it locks the thread.
  def render_content_html
    return if content_html_changed?

    self.content_html = Markdown::ParseForForum.(content_markdown)
  end
end
