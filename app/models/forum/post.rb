class Forum::Post < ApplicationRecord
  include Moderatable
  include UsesUploadedImages

  PER_PAGE = 40
  MAX_LENGTH = 100_000
  LINK = %r{https?://|www\.}i

  self.moderation_label_key = :forum_post

  # While Jev checks an untrusted author's post, only its author and moderators see it.
  AWAITING_CHECK_STATUSES = %i[unclassified unchecked_presume_unsafe].freeze

  # Postgres keeps search_vector up to date for the search (see Forum::Thread::Search).
  # Leaving it out stops every query from loading it, and it is as large as the post.
  self.ignored_columns += %w[search_vector]

  # The thread's posts_count is the number of posts everyone sees, so
  # Forum::Thread::UpdateCounts keeps it, and a counter cache would count every post.
  belongs_to :thread, class_name: "Forum::Thread"
  belongs_to :user
  belongs_to :reply_to_post, class_name: "Forum::Post", optional: true

  has_many :revisions, -> { order(:number) }, class_name: "Forum::PostRevision", inverse_of: :post, dependent: :destroy
  has_many :likes, class_name: "Forum::Like", dependent: :destroy
  # Deleting a post takes back the notifications about it, so their emails
  # aren't sent either.
  has_many :notifications, class_name: "User::Notification", as: :moderated_content, dependent: :destroy

  # Deleting a reply removes it. The only post with deleted_at set is an opening
  # post that its author deleted after others had replied: the thread stays, and
  # the post stays in its place with its content gone (see Forum::Post::Delete).
  scope :not_deleted, -> { where(deleted_at: nil) }
  # The posts that count towards the thread's last post. Posts that are waiting for
  # a moderator count as normal. A disabled author's posts show as deleted, so
  # they don't count.
  scope :shown, lambda {
    not_deleted.where.not(moderation_status: :rejected).
      where.not(user_id: User.where(moderation_status: :disabled).select(:id))
  }
  # The posts everyone sees as normal, so people can like, quote and reply to
  # them, and mark them as the answer (see Forum::Post.shown_to_others_sql).
  scope :shown_to_others, -> { not_deleted.where(shown_to_others_sql) }
  # The posts in a thread's list for this person. A reply waiting for Jev to check
  # it is missing for everyone but its author and moderators. So is a reply by a
  # disabled author, as a deleted reply is. Every other post keeps its place, the
  # opening post always, and Forum::SerializePost turns it into a placeholder if
  # the person can't read it.
  scope :listed_for, ->(user) { where(listed_for_sql(user)) }
  # The posts in the threads the user can see (see Forum::Thread.visible_to),
  # as listed for them. This replaces the scope from Moderatable.
  scope :visible_to, ->(user) { where(thread_id: Forum::Thread.visible_to(user).select(:id)).listed_for(user) }

  # The SQL for a post that others see as normal: Jev or a moderator has cleared
  # it (or it needs no check), and its author is neither in purgatory nor disabled.
  # A query that names forum_posts differently, such as "replies", passes the name.
  def self.shown_to_others_sql(posts = "forum_posts")
    visible = Moderatable::VISIBLE_STATUSES.map { |status| moderation_statuses[status] }
    restricted = User.moderation_statuses.values_at("purgatory", "disabled")
    sanitize_sql_array([<<~SQL.squish, visible, restricted])
      #{posts}.moderation_status IN (?) AND NOT EXISTS (
        SELECT 1 FROM users WHERE users.id = #{posts}.user_id AND users.moderation_status IN (?)
      )
    SQL
  end

  # The SQL for Forum::Post.listed_for, for queries that combine it with other conditions.
  def self.listed_for_sql(user)
    return "TRUE" if Forum.moderator?(user)

    awaiting = AWAITING_CHECK_STATUSES.map { |status| moderation_statuses[status] }
    listed = sanitize_sql_array([<<~SQL.squish, awaiting, User.moderation_statuses[:disabled]])
      forum_posts.number = 1 OR (forum_posts.moderation_status NOT IN (?) AND NOT EXISTS (
        SELECT 1 FROM users WHERE users.id = forum_posts.user_id AND users.moderation_status = ?
      ))
    SQL
    user ? sanitize_sql_array(["((#{listed}) OR forum_posts.user_id = ?)", user.id]) : listed
  end

  # The thread's posts_count and last_visible_post_number: how many posts
  # everyone sees, and the number of the last of them. Lists compare readings
  # with the number, so a reply waiting for Jev doesn't leave a thread unread.
  def self.everyone_sees_counts(thread_id)
    count, last = listed_for(nil).where(thread_id:).pick(Arel.sql("COUNT(*)"), Arel.sql("COALESCE(MAX(forum_posts.number), 0)"))
    { posts_count: count, last_visible_post_number: last }
  end

  # A moderator can't open the posts in an area they can't see, such as
  # Maintainer admins (see Forum.audiences).
  def self.moderation_unreadable_by(moderator)
    hidden = Forum::Category.all - Forum::Category.visible_to(moderator)
    return nil if hidden.empty?

    where(thread_id: Forum::Thread.where(category: hidden).select(:id))
  end

  # The SQL for a post whose content this person can read. Moderators read every
  # post, and authors read their own.
  def self.readable_by_sql(user)
    return "TRUE" if Forum.moderator?(user)
    return shown_to_others_sql if user.nil?

    sanitize_sql_array(["((#{shown_to_others_sql}) OR forum_posts.user_id = ?)", user.id])
  end

  validates :content_markdown, presence: true, length: { maximum: MAX_LENGTH }

  before_save :render_content_html, if: :content_markdown_changed?
  uploaded_images_in :content_markdown

  # Used by forum:rerender_posts. It leaves updated_at alone, so the post doesn't look edited.
  def render_content_html! = update_column(:content_html, Markdown::ParseForForum.(content_markdown))

  # Copies the images from other sites into our uploaded images, in a job (see
  # Forum::Post::CopyRemoteImages). A post with no image syntax skips the job.
  def copy_remote_images_later
    return unless content_markdown.match?(/!\[|<img/i)

    Forum::Post::CopyRemoteImages.defer(self)
  end

  # Fetches the titles of other sites' pages that the post links to, in a job
  # (see LinkTitle::FetchForContent).
  def fetch_link_titles_later
    return unless content_markdown.match?(LINK)

    LinkTitle::FetchForContent.defer(self)
  end

  # The post's revisions count too, so an image edited out of a post still
  # shows in its edit history.
  def uploaded_images_markdown = [content_markdown, *revisions.pluck(:content_markdown)].join("\n")

  def deleted? = deleted_at.present?
  def author?(user) = user.present? && user.id == user_id
  # Others see the post as normal, so they can like, quote and reply to it, and
  # mark it as the answer.
  def shown_to_others? = !deleted? && moderation_visibility_for(nil) == Moderatable::VISIBLE

  # A deleted opening post has no content left, so everyone sees a placeholder.
  # Others also see one in place of a post that is pending moderation or by a
  # disabled author (see Moderatable#moderation_visibility_for). Authors read their own.
  def content_visible_to?(user)
    thread.visible_to?(user) && !deleted? && moderation_visibility_for(user) == Moderatable::VISIBLE
  end

  # Authors can edit their posts. Moderators can edit anyone's, locked threads included.
  # Nobody edits a flagged post while a moderator decides on it.
  def editable_by?(user)
    (author?(user) || Forum.moderator?(user)) && !deleted? && !moderation_flagged? && thread.accepts_edits_from?(user)
  end

  # Authors can delete their posts even in locked threads, and moderators can
  # delete anyone's. For the opening post, Forum::Post::Delete decides whether
  # the thread goes too.
  def deletable_by?(user) = (author?(user) || Forum.moderator?(user)) && !deleted?

  def deletes_thread? = number == 1 && thread.deleted_with_opening_post?

  # Its review items stay, with what it said, as the moderators' record, and
  # any still open are closed, however the post is destroyed.
  # Forum::Post::Delete and Forum::Thread::Delete close them first, with the
  # person who deleted it.
  def settle_moderation_items! = Moderation::CloseItemsAboutDeletedContent.([self])

  # Whether the post is in this person's list of the thread's posts, as
  # Forum::Post.listed_for decides.
  def listed_for?(viewer)
    return true if number == 1 || Forum.moderator?(viewer) || author?(viewer)

    !moderation_status.to_sym.in?(AWAITING_CHECK_STATUSES) && !user.disabled?
  end

  def resolution? = thread.resolution_post_id == id

  # Rejecting a forum post deletes it (see moderation_status_changed!).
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

  # Hiding or showing a post can change whether its thread is listed, and the
  # thread's counts, last poster and participants. A moderator rejecting a post
  # deletes it, as Delete does. Once others can see an author's first post, they
  # have joined the forum (see Badges::DiscourserBadge).
  def moderation_status_changed!
    return Forum::Post::Delete.(self, actor: moderation_actor) if moderation_rejected?

    Forum::Thread::UpdateVisibility.(thread)
    Forum::Thread::UpdateCounts.(thread)
    self.class.award_discourser_badge_later(user, context: self)
  end

  # An author in purgatory or disabled holds back their threads, and their
  # replies stop keeping others' threads listed, so going into or out of either
  # state changes the threads they started or replied to. Others don't see
  # their posts as normal, so the threads' People columns leave them out. A
  # disabled author's posts show as deleted, so their threads' counts are
  # worked out again, as when a post is deleted, which does the People column
  # too. Enabling them again brings the counts back.
  def self.moderation_author_status_changed!(user, from:)
    statuses = [from.to_s, user.moderation_status.to_s]
    return unless statuses.intersect?(%w[purgatory disabled])

    Forum::Thread::UpdateVisibilities.(Forum::Thread.started_or_replied_to_by(user))
    disabled = statuses.include?("disabled")

    Forum::Thread.where(id: where(user_id: user.id).select(:thread_id)).find_each do |thread|
      disabled ? Forum::Thread::UpdateCounts.defer(thread) : thread.update_posters_later
    end

    # Coming out of purgatory shows their posts to others.
    award_discourser_badge_later(user) unless user.in_purgatory? || user.disabled?
  end

  # The job runs once the status change is saved, so it sees the post as others do.
  def self.award_discourser_badge_later(user, context: nil)
    ActiveRecord.after_all_transactions_commit do
      AwardBadgeJob.perform_later(user, :discourser, context:)
    end
  end

  private
  # Forum::Post::Create renders the HTML before it locks the thread, so the
  # lock is held only briefly. HTML set with the markdown is kept.
  def render_content_html
    return if content_html_changed?

    self.content_html = Markdown::ParseForForum.(content_markdown)
  end
end
