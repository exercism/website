# Inside the Forum namespace, Thread means this class. Use ::Thread for Ruby's.
class Forum::Thread < ApplicationRecord
  PER_PAGE = 30
  REPUTATION_WAIT = 7.days
  # Long enough for a queued job and its retries to finish.
  REPUTATION_REQUEUE_AFTER = 1.day

  # Postgres maintains search_vector, so no query should load it.
  self.ignored_columns += %w[search_vector]

  attribute :category, Forum::Category::Type.new
  belongs_to :user
  belongs_to :last_post_user, class_name: "User", optional: true
  belongs_to :resolution_post, class_name: "Forum::Post", optional: true
  belongs_to :resolution_marked_by, class_name: "User", optional: true
  belongs_to :track, optional: true
  belongs_to :exercise, optional: true

  has_many :posts, -> { order(:number) }, class_name: "Forum::Post", inverse_of: :thread, dependent: :destroy
  has_one :first_post, -> { where(number: 1) }, class_name: "Forum::Post", inverse_of: :thread, dependent: nil
  # Lets lists preload the opening post without its content.
  has_one :first_post_status, -> { where(number: 1).select(:id, :thread_id, :number, :moderation_status, :created_at) },
    class_name: "Forum::Post", inverse_of: false, dependent: nil
  has_many :readings, class_name: "Forum::ThreadReading", dependent: :delete_all
  has_many :watches, class_name: "Forum::ThreadWatch", dependent: :delete_all
  has_many :anonymous_views, class_name: "Forum::ThreadAnonymousView", dependent: :delete_all

  scope :visible_to, lambda { |user|
    threads = where(category: Forum::Category.visible_to(user))
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.or_own_sql("forum_threads.visible", user))
  }
  scope :listed_for, lambda { |user|
    threads = visible_to(user)
    next threads unless Forum.moderator?(user)

    threads.where("forum_threads.visible OR forum_threads.id NOT IN (?)",
      Forum::Post.where(number: 1, moderation_status: :author_disabled).select(:thread_id))
  }
  scope :listed, -> { where(visible: true) }
  scope :started_or_replied_to_by, lambda { |user|
    where(user_id: user.id).or(where(id: Forum::Post.where(user_id: user.id).where("forum_posts.number > 1").select(:thread_id)))
  }
  scope :latest_first, -> { order(last_posted_at: :desc, id: :desc) }
  scope :pinned_first, lambda { |category|
    pinned_here = sanitize_sql_array(["CASE WHEN forum_threads.category = ? THEN pinned_at END", category.key.to_s])
    order(Arel.sql("#{pinned_here} DESC NULLS LAST"))
  }
  scope :top_first, -> { order(likes_count: :desc, posts_count: :desc, id: :desc) }
  scope :resolved, -> { where.not(resolution_post_id: nil) }
  scope :unresolved, -> { where(resolution_post_id: nil) }
  scope :awaiting_reputation, lambda {
    listed.where(reputation_awarded: false).
      where("forum_threads.resolution_post_id IS NOT NULL OR forum_threads.last_posted_at < ?", REPUTATION_WAIT.ago)
  }
  scope :not_queued_for_reputation, lambda {
    where("forum_threads.reputation_queued_at IS NULL OR forum_threads.reputation_queued_at < ?", REPUTATION_REQUEUE_AFTER.ago)
  }

  def self.held_by_author_sql(threads)
    sanitize_sql_array([<<~SQL.squish, User.moderation_statuses[:purgatory]])
      EXISTS (
        SELECT 1 FROM users authors
        WHERE authors.id = #{threads}.user_id AND authors.moderation_status = ?
      )
    SQL
  end

  def self.or_own_sql(sql, user)
    return [sql] if user.nil?

    ["(#{sql}) OR forum_threads.user_id = ?", user.id]
  end

  scope :unread_for, lambda { |user|
    joins(:readings).where(forum_thread_readings: { user_id: user.id }).
      joins(:watches).where(forum_thread_watches: { user_id: user.id, watching: true }).
      where(newer_than_reading_sql(user))
  }

  def self.newer_than_reading_sql(user)
    return "forum_threads.last_visible_post_number > forum_thread_readings.last_read_post_number" unless Forum.moderator?(user)

    # The last number given out can belong to a deleted post, or to a Discourse small action
    # that wasn't imported, so check that a post is there.
    sanitize_sql_array([<<~SQL.squish, Forum::Post.moderation_statuses[:author_disabled]])
      forum_threads.last_post_number > forum_thread_readings.last_read_post_number AND EXISTS (
        SELECT 1 FROM forum_posts newer_posts
        WHERE newer_posts.thread_id = forum_threads.id AND newer_posts.deleted_at IS NULL
          AND newer_posts.number > forum_thread_readings.last_read_post_number
          AND newer_posts.moderation_status <> ?
      )
    SQL
  end

  validates :category, presence: true
  validates :title, presence: true, length: { minimum: 5, maximum: 255 }
  validates :locale, inclusion: { in: Forum::THREAD_LOCALES }, allow_nil: true
  validate :exercise_belongs_to_track

  before_validation do
    self.slug = title.to_s.parameterize.first(100).presence || "thread" if title_changed? || slug.blank?
    self.last_posted_at ||= Time.current
    self.locale = nil if category && !category.locale_specific?
  end

  # Not before_validation, because the Discourse import saves without validating.
  before_save do
    self.title_html = Markdown::ParseForumTitle.(title) if title_changed? || title_html.nil?
  end

  def title_text = Markdown::ParseForumTitle.(title, plain_text: true)

  def resolved? = resolution_post_id.present?

  def self.participants_by_id(threads)
    ids = threads.flat_map { |thread| [thread.user_id, thread.last_post_user_id, *thread.participant_ids] }
    users = User.includes(:profile).where(id: ids.compact.uniq).to_a
    ActiveRecord::Associations::Preloader.new(
      records: threads.to_a, associations: %i[user last_post_user], available_records: users
    ).()
    users.index_by(&:id)
  end

  def pinned? = pinned_at.present?
  def locked? = locked_at.present?

  # Must match Forum::Thread.visible_to.
  def visible_to?(user)
    return false unless category.visible_to?(user)

    visible? || Forum.moderator?(user) || user&.id == user_id
  end

  # Every reply is posted after the opening post.
  def last_post_reply? = first_post_status.present? && last_posted_at > first_post_status.created_at

  def first_post_pending_moderation?
    status = first_post_status&.moderation_status.to_s
    status.in?(Forum::Thread::UpdateVisibility::HELD_OPENING_POST_STATUSES) || user.in_purgatory?
  end

  # Must match Forum::Thread.held_by_author_sql.
  def held_by_author?(author = user) = author.in_purgatory?

  # Must match the SQL in Forum::Thread::UpdateVisibilities.
  def shown_replies_by_others?
    Forum::Post.shown_to_others.where(thread_id: id).where.not(number: 1).where.not(user_id:).exists?
  end

  def accepts_edits_from?(user) = !locked? || Forum.moderator?(user)
  def accepts_replies_from?(user) = accepts_edits_from?(user)

  def title_editable_by?(user)
    return false if user.nil?
    return true if Forum.moderator?(user)

    user.id == user_id && !locked? && first_post.present? && !first_post.deleted? && !first_post.moderation_flagged?
  end

  def moderation_type = :forum_thread_title
  def moderation_text = title
  def moderation_label = I18n.t("moderation.labels.forum_thread_title")
  def moderation_context = I18n.t("moderation.contexts.forum_thread_title", title: title_text)
  def moderation_url = Exercism::Routes.forum_thread_url(slug, self)
  def moderation_reject_consequence = :title_restored
  def moderation_restore_text!(text) = Forum::Thread::UpdateTitle.(self, text)

  def deletable_by?(user)
    return false if user.nil?

    Forum.moderator?(user) || (user.id == user_id && !replied_to_by_others?)
  end

  def replied_to_by_others? = shown_replies_by_others?

  def deleted_with_opening_post? = !replied_to_by_others?

  def resolution_markable_by?(user)
    return false if user.nil?

    user.id == user_id || Forum.moderator?(user)
  end

  def new_for_user?(reading)
    reading.nil? && created_at > Forum::NEW_THREAD_PERIOD.ago
  end

  def update_posters_later = Forum::Thread::UpdatePosters.defer(self)

  private
  def exercise_belongs_to_track
    return if exercise.nil? || exercise.track_id == track_id

    errors.add(:exercise, :not_in_track)
  end
end
