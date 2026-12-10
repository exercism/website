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

  # What the user can read: the threads in the categories they can see.
  # Moderators see the ones hidden from others while they wait for moderation
  # too (see Forum::Thread.hidden_from_others_sql). Authors see their own.
  scope :visible_to, lambda { |user|
    threads = where(category: Forum::Category.visible_to(user))
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.unless_own_sql(hidden_from_others_sql, user))
  }
  # The threads in this person's lists, searches and counts. A thread whose
  # opening post is pending moderation can still be opened, but it stays out of
  # lists for everyone but its author and moderators.
  scope :listed_for, lambda { |user|
    threads = visible_to(user)
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.unless_own_sql(unlisted_sql, user))
  }
  # The threads in everyone's lists, for the counts that are the same for everyone.
  scope :listed, -> { where("NOT (#{unlisted_sql})") }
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

  # The SQL for a thread that only its author and moderators can see, until
  # someone else has replied (see shown_replies_by_others_sql): its author is
  # disabled, or its opening post is being checked. The opening post is being
  # checked while it waits for Jev, or if its author was in purgatory when they
  # started it. Threads started before the author went into purgatory stay,
  # with their posts shown as pending moderation. Once someone else has
  # replied, the thread stays for everyone, so they can get back to it, with
  # its opening post shown as deleted or as being checked.
  def self.hidden_from_others_sql = "forum_threads.id IN (#{moderated_threads_sql(hidden_condition_sql('moderated'))})"

  # The SQL for a thread that is in nobody's lists but its author's and moderators':
  # it is hidden from others, or its opening post is flagged and nobody else has
  # replied.
  def self.unlisted_sql = "forum_threads.id IN (#{moderated_threads_sql(unlisted_condition_sql('moderated'))})"

  # The threads that match the condition, which names the thread `moderated`.
  # A list checks each thread it might show against the moderation rules, so
  # the condition runs only for the few threads that moderation can hide: those
  # started by an author in purgatory or disabled, and those with an opening
  # post that is waiting for a check or flagged. Postgres finds them once for
  # each query, and every other thread is a lookup in that list.
  def self.moderated_threads_sql(condition)
    sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
      SELECT moderated.id FROM forum_threads moderated
      WHERE moderated.id IN (
        SELECT authored.id FROM forum_threads authored
        INNER JOIN users moderated_authors ON moderated_authors.id = authored.user_id
        WHERE moderated_authors.moderation_status IN (:purgatory, :disabled)
        UNION ALL
        SELECT checked_posts.thread_id FROM forum_posts checked_posts
        WHERE checked_posts.number = 1 AND checked_posts.moderation_status IN (:awaiting_check, :flagged)
      ) AND (#{condition})
    SQL
  end

  def self.hidden_condition_sql(threads)
    sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
      ((EXISTS (
        SELECT 1 FROM users authors
        WHERE authors.id = #{threads}.user_id AND authors.moderation_status = :disabled
      ) OR EXISTS (
        SELECT 1 FROM forum_posts first_posts
        WHERE first_posts.thread_id = #{threads}.id AND first_posts.number = 1
          AND first_posts.moderation_status IN (:awaiting_check)
      ) OR EXISTS (
        SELECT 1 FROM users authors
        WHERE authors.id = #{threads}.user_id
          AND authors.moderation_status = :purgatory AND #{threads}.created_at >= #{purgatory_started_sql}
      )) AND NOT (#{shown_replies_by_others_sql(threads)}))
    SQL
  end

  def self.unlisted_condition_sql(threads)
    sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
      (#{hidden_condition_sql(threads)}) OR (EXISTS (
        SELECT 1 FROM forum_posts first_posts
        WHERE first_posts.thread_id = #{threads}.id AND first_posts.number = 1
          AND first_posts.moderation_status = :flagged
      ) AND NOT (#{shown_replies_by_others_sql(threads)}))
    SQL
  end

  # The SQL for a thread with a reply that others see as normal, by someone
  # other than its author. Once someone else has replied, a thread whose
  # opening post is being checked stays in everyone's lists, with the opening
  # post shown as being checked, so the conversation can carry on.
  def self.shown_replies_by_others_sql(threads)
    sanitize_sql_array([<<~SQL.squish, *moderation_sql_values])
      EXISTS (
        SELECT 1 FROM forum_posts replies
        WHERE replies.thread_id = #{threads}.id AND replies.number > 1
          AND replies.user_id <> #{threads}.user_id
          AND replies.moderation_status IN (:visible)
          AND NOT EXISTS (
            SELECT 1 FROM users reply_authors
            WHERE reply_authors.id = replies.user_id AND reply_authors.moderation_status IN (:purgatory, :disabled)
          )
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
      visible: Moderatable::VISIBLE_STATUSES.map { |status| Forum::Post.moderation_statuses[status] },
      disabled: User.moderation_statuses[:disabled],
      purgatory: User.moderation_statuses[:purgatory]
    }]
  end
  private_class_method :moderated_threads_sql, :hidden_condition_sql, :unlisted_condition_sql,
    :shown_replies_by_others_sql, :purgatory_started_sql, :moderation_sql_values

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
    # Only some categories' lists are split by track, so a thread elsewhere,
    # or moved there, would show a track no list can filter by.
    self.track = self.exercise = nil if category && !category.track_specific?
  end

  def resolved? = resolution_post_id.present?

  # Only a thread's own page shows this, so it is counted when asked for.
  def watchers_count = watches.watching.count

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

  # A thread hidden from others while it waits for moderation is a 404 for
  # everyone but its author and moderators.
  def visible_to?(user)
    return false unless category.visible_to?(user)
    return true if Forum.moderator?(user)

    user&.id == user_id || !hidden_from_others?
  end

  # Others see the opening post as being checked, or as deleted for a disabled
  # author, so lists show the thread with no author.
  def first_post_pending_moderation?
    status = first_post_status&.moderation_status.to_s
    status == "flagged" || status.in?(AWAITING_CHECK_STATUS_NAMES) || user.in_purgatory? || user.disabled?
  end

  # See Forum::Thread.hidden_from_others_sql, which this matches.
  def hidden_from_others?
    hidden = user.disabled? ||
             first_post_status&.moderation_status.to_s.in?(AWAITING_CHECK_STATUS_NAMES) ||
             (user.in_purgatory? && (user.purgatory_started_at.nil? || created_at >= user.purgatory_started_at))
    hidden && !shown_replies_by_others?
  end

  # See Forum::Thread.shown_replies_by_others_sql, which this matches. These are
  # the replies everyone, the thread's author included, sees as normal.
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
