# Inside the Forum namespace, Thread means this class. Use ::Thread for Ruby's.
class Forum::Thread < ApplicationRecord
  PER_PAGE = 30
  AWAITING_CHECK_STATUS_NAMES = Forum::Post::AWAITING_CHECK_STATUSES.map(&:to_s).freeze
  private_constant :AWAITING_CHECK_STATUS_NAMES
  REPUTATION_WAIT = 7.days
  # A thread queued for scoring isn't queued again until its job has had time
  # to finish, with Sidekiq's retries, so a thread that keeps failing is tried
  # once a day.
  REPUTATION_REQUEUE_AFTER = 1.day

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
  has_many :readings, class_name: "Forum::ThreadReading", dependent: :delete_all
  has_many :watches, class_name: "Forum::ThreadWatch", dependent: :delete_all
  has_many :anonymous_views, class_name: "Forum::ThreadAnonymousView", dependent: :delete_all

  # What the user can open: the threads in the categories they can see. Others
  # can't open a thread that is out of lists (see Forum::Thread::UpdateVisibility),
  # unless the only thing holding it is a flagged opening post, which they see
  # as being checked. Moderators see every thread, and authors their own.
  scope :visible_to, lambda { |user|
    threads = where(category: Forum::Category.visible_to(user))
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.or_own_sql(openable_sql, user))
  }
  # The threads in this person's lists, searches and counts.
  scope :listed_for, lambda { |user|
    threads = where(category: Forum::Category.visible_to(user))
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.or_own_sql("forum_threads.visible", user))
  }
  # The threads in everyone's lists, for the counts that are the same for everyone.
  scope :listed, -> { where(visible: true) }
  scope :started_or_replied_to_by, lambda { |user|
    where(user_id: user.id).or(where(id: Forum::Post.where(user_id: user.id).where("forum_posts.number > 1").select(:thread_id)))
  }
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
  scope :not_queued_for_reputation, lambda {
    where("forum_threads.reputation_queued_at IS NULL OR forum_threads.reputation_queued_at < ?", REPUTATION_REQUEUE_AFTER.ago)
  }

  # The SQL for a thread that others can open. A thread out of lists has no
  # reply from anyone else that others see, so only its opening post and its
  # author can be holding it. If its author isn't held, its opening post is
  # flagged, and others see that post as being checked.
  def self.openable_sql
    sanitize_sql_array([<<~SQL.squish, Forum::Post.moderation_statuses[:flagged]])
      forum_threads.visible OR forum_threads.id IN (
        SELECT flagged_posts.thread_id FROM forum_posts flagged_posts
        INNER JOIN forum_threads flagged_threads ON flagged_threads.id = flagged_posts.thread_id
        WHERE flagged_posts.number = 1 AND flagged_posts.moderation_status = ?
          AND NOT #{held_by_author_sql('flagged_threads')}
      )
    SQL
  end

  # The SQL for a thread held back by its author, as held_by_author? decides,
  # where `threads` names the thread in the query.
  def self.held_by_author_sql(threads)
    sanitize_sql_array([<<~SQL.squish, User.moderation_statuses[:disabled], User.moderation_statuses[:purgatory]])
      EXISTS (
        SELECT 1 FROM users authors
        WHERE authors.id = #{threads}.user_id AND (
          authors.moderation_status = ? OR (
            authors.moderation_status = ? AND #{threads}.created_at >= COALESCE((
              SELECT MAX(moderation_actions.created_at) FROM moderation_actions
              WHERE moderation_actions.user_id = authors.id AND moderation_actions.action = 'purgatory'
            ), '-infinity')
          )
        )
      )
    SQL
  end

  # The condition for the threads that match the SQL, plus the user's own.
  def self.or_own_sql(sql, user)
    return [sql] if user.nil?

    ["(#{sql}) OR forum_threads.user_id = ?", user.id]
  end

  # The SQL for a thread, joined to the user's reading, with a post after the
  # last one they read. Members compare the reading with the last post everyone
  # sees, so a reply waiting for Jev doesn't leave a thread unread. Their own
  # hidden replies don't count, as writing a post moves its author's reading to
  # it (Forum::Post::Create). Moderators also see replies waiting for Jev and
  # disabled authors' replies, so for them this looks for a post.
  def self.unread_sql(user)
    return "forum_threads.last_visible_post_number > forum_thread_readings.last_read_post_number" unless Forum.moderator?(user)

    <<~SQL.squish
      EXISTS (
        SELECT 1 FROM forum_posts
        WHERE forum_posts.thread_id = forum_threads.id
          AND forum_posts.deleted_at IS NULL
          AND forum_posts.number > forum_thread_readings.last_read_post_number
      )
    SQL
  end

  validates :category, presence: true
  validates :title, presence: true, length: { minimum: 5, maximum: 255 }
  validate :exercise_belongs_to_track

  before_validation do
    self.slug = title.to_s.parameterize.first(100).presence || "thread" if title_changed? || slug.blank?
    self.last_posted_at ||= Time.current
    # Only some categories' lists are split by track, so a thread elsewhere,
    # or moved there, would show a track no list can filter by.
    self.track = self.exercise = nil if category && !category.track_specific?
  end

  def resolved? = resolution_post_id.present?

  # The users in the threads' rows, keyed by id, in one query: each thread's
  # People column, and its starter and last poster, which it sets on threads
  # that haven't loaded them.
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

  # A thread out of lists is a 404 for everyone but its author and moderators,
  # unless only a flagged opening post holds it (see Forum::Thread.openable_sql,
  # which this matches).
  def visible_to?(user)
    return false unless category.visible_to?(user)
    return true if Forum.moderator?(user) || user&.id == user_id

    visible? || (first_post_status.present? && first_post_status.moderation_flagged? && !held_by_author?)
  end

  # Others see the opening post as being checked, or as deleted for a disabled
  # author, so lists show the thread with no author.
  def first_post_pending_moderation?
    status = first_post_status&.moderation_status.to_s
    status == "flagged" || status.in?(AWAITING_CHECK_STATUS_NAMES) || user.in_purgatory? || user.disabled?
  end

  # Its author is disabled, or started it while in purgatory. Threads started
  # before the author went into purgatory stay, with their posts shown as being
  # checked. A user with no record of going into purgatory has been there since
  # before moderation, so all their threads count. Forum::Thread.held_by_author_sql
  # matches this.
  def held_by_author?(author = user)
    return true if author.disabled?
    return false unless author.in_purgatory?

    author.purgatory_started_at.nil? || created_at >= author.purgatory_started_at
  end

  # These are the replies everyone, the thread's author included, sees as
  # normal. Forum::Thread::UpdateVisibilities matches this.
  def shown_replies_by_others?
    Forum::Post.shown_to_others.where(thread_id: id).where.not(number: 1).where.not(user_id:).exists?
  end

  # Once a thread is locked, only moderators can edit posts in it or reply to it.
  def accepts_edits_from?(user) = !locked? || Forum.moderator?(user)
  def accepts_replies_from?(user) = accepts_edits_from?(user)

  # Moderators can delete any thread. Authors can delete their thread, with
  # their own replies, until someone else replies. After that, deleting the
  # opening post leaves the replies in place.
  def deletable_by?(user)
    return false if user.nil?

    Forum.moderator?(user) || (user.id == user_id && !replied_to_by_others?)
  end

  # Only the replies the author sees as normal count. Replies waiting for Jev,
  # flagged, or by authors in purgatory or disabled don't, and are deleted with
  # the thread.
  def replied_to_by_others? = shown_replies_by_others?

  # Deleting the opening post deletes the whole thread until someone else
  # replies. After that, the thread stays (see Forum::Post::Delete).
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
  # A thread about an exercise is also about that exercise's track.
  def exercise_belongs_to_track
    return if exercise.nil? || exercise.track_id == track_id

    errors.add(:exercise, :not_in_track)
  end
end
