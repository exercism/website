# Inside the Forum namespace, Thread means this class. Use ::Thread for Ruby's.
class Forum::Thread < ApplicationRecord
  PER_PAGE = 30
  REPUTATION_WAIT = 7.days

  # Postgres keeps search_vector up to date for the search (see Forum::Thread::Search).
  # Leaving it out stops every query from loading it.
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
  # Only what lists need to know about the opening post, so they can preload it
  # without its content.
  has_one :first_post_status, -> { where(number: 1).select(:id, :thread_id, :number, :moderation_status) },
    class_name: "Forum::Post", inverse_of: false, dependent: nil
  has_many :readings, class_name: "Forum::ThreadReading", dependent: :destroy
  has_many :watches, class_name: "Forum::ThreadWatch", dependent: :delete_all
  has_many :anonymous_views, class_name: "Forum::ThreadAnonymousView", dependent: :delete_all

  # What the user can read: the threads in the categories they can see.
  # Moderators see the deleted ones too, and the ones hidden from others while
  # they wait for moderation (see Forum::Thread.hidden_from_others_sql). Authors
  # see their own.
  scope :visible_to, lambda { |user|
    threads = where(category: Forum::Category.visible_to(user))
    next threads if Forum.moderator?(user)

    threads.not_deleted.where(*Forum::Thread.unless_own_sql(hidden_from_others_sql, user))
  }
  # The threads in this person's lists, searches and counts. A thread whose
  # opening post is pending moderation can still be opened, but it stays out of
  # lists for everyone but its author and moderators.
  scope :listed_for, lambda { |user|
    threads = visible_to(user).not_deleted
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.unless_own_sql(unlisted_sql, user))
  }
  # The threads in everyone's lists, for the counts that are the same for everyone.
  scope :listed, -> { not_deleted.where("NOT (#{unlisted_sql})") }
  # A deleted thread is in no list, for anyone.
  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :latest_first, -> { order(last_posted_at: :desc, id: :desc) }
  scope :pinned_first, -> { order(Arel.sql("pinned_at DESC NULLS LAST")) }
  scope :top_first, -> { order(likes_count: :desc, posts_count: :desc, id: :desc) }
  scope :resolved, -> { where.not(resolution_post_id: nil) }
  scope :unresolved, -> { where(resolution_post_id: nil) }
  # The threads ready for Forum::Thread::AwardReputation: their answer is marked, or
  # nobody has posted in them for a while.
  scope :awaiting_reputation, lambda {
    listed.where(reputation_awarded: false).
      where("forum_threads.resolution_post_id IS NOT NULL OR forum_threads.last_posted_at < ?", REPUTATION_WAIT.ago)
  }

  # The SQL for a thread that only its author and moderators can see: its opening
  # post is waiting for Jev, its author is disabled, or its author was in
  # purgatory when they started it. Threads started before the author went into
  # purgatory stay, with their posts shown as pending moderation.
  def self.hidden_from_others_sql
    sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
      EXISTS (
        SELECT 1 FROM forum_posts first_posts
        WHERE first_posts.thread_id = forum_threads.id AND first_posts.number = 1
          AND first_posts.moderation_status IN (:awaiting_check)
      ) OR EXISTS (
        SELECT 1 FROM users authors
        WHERE authors.id = forum_threads.user_id
          AND (authors.moderation_status = :disabled
            OR (authors.moderation_status = :purgatory AND forum_threads.created_at >= #{purgatory_started_sql}))
      )
    SQL
  end

  # The SQL for a thread that is in nobody's lists but its author's and moderators':
  # it is hidden from others, or its opening post is flagged.
  def self.unlisted_sql
    sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
      (#{hidden_from_others_sql}) OR EXISTS (
        SELECT 1 FROM forum_posts first_posts
        WHERE first_posts.thread_id = forum_threads.id AND first_posts.number = 1
          AND first_posts.moderation_status = :flagged
      )
    SQL
  end

  # When the author last went into purgatory. A user who has no record of it
  # has been there since before moderation, so all their threads count.
  def self.purgatory_started_sql
    <<~SQL.squish
      COALESCE((
        SELECT MAX(moderation_actions.created_at) FROM moderation_actions
        WHERE moderation_actions.user_id = authors.id AND moderation_actions.action = 'purgatory'
      ), '-infinity')
    SQL
  end

  def self.moderation_sql_values
    [{
      awaiting_check: Forum::Post::AWAITING_CHECK_STATUSES.map { |status| Forum::Post.moderation_statuses[status] },
      flagged: Forum::Post.moderation_statuses[:flagged],
      disabled: User.moderation_statuses[:disabled],
      purgatory: User.moderation_statuses[:purgatory]
    }]
  end
  private_class_method :purgatory_started_sql, :moderation_sql_values

  # The condition for the threads that don't match the SQL, plus the user's own.
  def self.unless_own_sql(sql, user)
    return ["NOT (#{sql})"] if user.nil?

    ["NOT (#{sql}) OR forum_threads.user_id = ?", user.id]
  end

  validates :category, presence: true
  validates :title, presence: true, length: { minimum: 5, maximum: 255 }
  validate :exercise_belongs_to_track

  before_validation do
    self.slug = title.to_s.parameterize.first(100).presence || "thread" if title_changed? || slug.blank?
    self.last_posted_at ||= Time.current
  end

  def resolved? = resolution_post_id.present?

  # Only a thread's own page shows this, so it is counted when asked for.
  def watchers_count = watches.watching.count

  # The users in the threads' People columns, keyed by id, in one query.
  def self.participants_by_id(threads)
    User.includes(:profile).where(id: threads.flat_map(&:participant_ids).uniq).index_by(&:id)
  end

  def pinned? = pinned_at.present?
  def closed? = closed_at.present?
  def deleted? = deleted_at.present?

  # A deleted thread is a 404 for everyone but moderators, its author included.
  # A thread hidden from others while it waits for moderation is a 404 for
  # everyone but its author and moderators.
  def visible_to?(user)
    return false unless category.visible_to?(user)
    return true if Forum.moderator?(user)

    !deleted? && (user&.id == user_id || !hidden_from_others?)
  end

  # Others see the opening post as pending moderation, so lists leave the thread out.
  def first_post_pending_moderation? = !!first_post_status&.moderation_flagged? || user.in_purgatory?

  # See Forum::Thread.hidden_from_others_sql, which this matches.
  def hidden_from_others?
    return true if first_post_status&.moderation_status.to_s.in?(Forum::Post::AWAITING_CHECK_STATUSES.map(&:to_s))
    return true if user.disabled?

    user.in_purgatory? && (user.purgatory_started_at.nil? || created_at >= user.purgatory_started_at)
  end

  # Once a thread is closed, only moderators can edit posts in it or reply to it.
  def accepts_edits_from?(user) = !closed? || Forum.moderator?(user)
  def accepts_replies_from?(user) = !deleted? && accepts_edits_from?(user)

  # As on Discourse, authors can delete their thread until someone else replies.
  # Moderators can delete any thread.
  def deletable_by?(user)
    return false if user.nil? || deleted?

    Forum.moderator?(user) || (user.id == user_id && !replied_to_by_others?)
  end

  def replied_to_by_others? = posts.not_deleted.where.not(user_id:).exists?

  def resolution_markable_by?(user)
    return false if user.nil? || deleted?

    user.id == user_id || Forum.moderator?(user)
  end

  def new_for_user?(reading)
    reading.nil? && created_at > Forum::NEW_THREAD_PERIOD.ago
  end

  # Post numbers are never reused, so this can be higher than posts_count,
  # which counts the posts that haven't been deleted.
  def last_post_number = Forum::Post.where(thread_id: id).maximum(:number).to_i

  def update_posters_later = Forum::Thread::UpdatePosters.defer(self)

  private
  # A thread about an exercise is also about that exercise's track.
  def exercise_belongs_to_track
    return if exercise.nil? || exercise.track_id == track_id

    errors.add(:exercise, :not_in_track)
  end
end
