# Inside the Forum namespace, Thread means this class. Use ::Thread for Ruby's.
class Forum::Thread < ApplicationRecord
  PER_PAGE = 30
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
  has_one :first_post_status, -> { where(number: 1).select(:id, :thread_id, :number, :moderation_status, :created_at) },
    class_name: "Forum::Post", inverse_of: false, dependent: nil
  has_many :readings, class_name: "Forum::ThreadReading", dependent: :delete_all
  has_many :watches, class_name: "Forum::ThreadWatch", dependent: :delete_all
  has_many :anonymous_views, class_name: "Forum::ThreadAnonymousView", dependent: :delete_all

  # What the user can open: the threads in the categories they can see. Others
  # can't open a thread that is out of lists (see Forum::Thread::UpdateVisibility).
  # Moderators can open every thread, and authors their own.
  scope :visible_to, lambda { |user|
    threads = where(category: Forum::Category.visible_to(user))
    next threads if Forum.moderator?(user)

    threads.where(*Forum::Thread.or_own_sql("forum_threads.visible", user))
  }
  # The threads in the user's lists, searches and counts. A thread out of
  # everyone's lists stays in moderators' lists while its opening post needs a
  # decision. If its author is disabled, it has nothing left for a moderator to
  # decide, so it is in nobody's lists.
  scope :listed_for, lambda { |user|
    threads = visible_to(user)
    next threads unless Forum.moderator?(user)

    threads.where("forum_threads.visible OR forum_threads.id NOT IN (?)",
      Forum::Post.where(number: 1, moderation_status: :author_disabled).select(:thread_id))
  }
  # The threads in everyone's lists, for the counts that are the same for everyone.
  scope :listed, -> { where(visible: true) }
  scope :started_or_replied_to_by, lambda { |user|
    where(user_id: user.id).or(where(id: Forum::Post.where(user_id: user.id).where("forum_posts.number > 1").select(:thread_id)))
  }
  scope :latest_first, -> { order(last_posted_at: :desc, id: :desc) }
  # A pin only counts in the list of the category the thread is in, so a thread
  # pinned in an area doesn't jump to the top of its parent's list.
  scope :pinned_first, lambda { |category|
    pinned_here = sanitize_sql_array(["CASE WHEN forum_threads.category = ? THEN pinned_at END", category.key.to_s])
    order(Arel.sql("#{pinned_here} DESC NULLS LAST"))
  }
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

  # The SQL for a thread held back by its author, as held_by_author? decides,
  # where `threads` names the thread in the query.
  def self.held_by_author_sql(threads)
    sanitize_sql_array([<<~SQL.squish, User.moderation_statuses[:purgatory]])
      EXISTS (
        SELECT 1 FROM users authors
        WHERE authors.id = #{threads}.user_id AND authors.moderation_status = ?
      )
    SQL
  end

  # The condition for the threads that match the SQL, plus the user's own.
  def self.or_own_sql(sql, user)
    return [sql] if user.nil?

    ["(#{sql}) OR forum_threads.user_id = ?", user.id]
  end

  # The threads that are unread for the user: they watch the thread, and it has
  # a post after the last one they read. A thread they opened but don't watch
  # keeps its reading, so it still opens where they left off, but isn't
  # unread.
  scope :unread_for, lambda { |user|
    joins(:readings).where(forum_thread_readings: { user_id: user.id }).
      joins(:watches).where(forum_thread_watches: { user_id: user.id, watching: true }).
      where(newer_than_reading_sql(user))
  }

  # The SQL for a thread, joined to the user's reading, with a post after the
  # last one they read. Members compare the reading with the last post everyone
  # sees, so a reply waiting for Jev doesn't leave a thread unread. Their own
  # hidden replies don't count, as writing a post moves its author's reading to
  # it (Forum::Post::Create). Moderators see every post but a disabled
  # author's. The last number given out can belong to a deleted post, or to a
  # Discourse small action that wasn't imported, so for them a post must really
  # be there.
  def self.newer_than_reading_sql(user)
    return "forum_threads.last_visible_post_number > forum_thread_readings.last_read_post_number" unless Forum.moderator?(user)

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

  # Before save, as the Discourse import saves without validating.
  before_save do
    self.title_html = Markdown::ParseForumTitle.(title) if title_changed? || title_html.nil?
  end

  # The title for places that take only text, such as the page's <title>.
  def title_text = Markdown::ParseForumTitle.(title, plain_text: true)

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
  # as Forum::Thread.visible_to decides.
  def visible_to?(user)
    return false unless category.visible_to?(user)

    visible? || Forum.moderator?(user) || user&.id == user_id
  end

  # Whether the thread's last post (last_posted_at and last_post_user) is a reply.
  # Every reply is posted after the opening post, so it is a reply if it is later.
  def last_post_reply? = first_post_status.present? && last_posted_at > first_post_status.created_at

  # Others see the opening post as being checked, or as deleted for a disabled
  # author, so lists show the thread with no author.
  def first_post_pending_moderation?
    status = first_post_status&.moderation_status.to_s
    status.in?(Forum::Thread::UpdateVisibility::HELD_OPENING_POST_STATUSES) || user.in_purgatory?
  end

  # Only new accounts go into purgatory, so all of a purgatory author's
  # threads are held. A disabled author's threads are held by their opening
  # posts' status. Forum::Thread.held_by_author_sql matches this.
  def held_by_author?(author = user) = author.in_purgatory?

  # These are the replies everyone, the thread's author included, sees as
  # normal. Forum::Thread::UpdateVisibilities matches this.
  def shown_replies_by_others?
    Forum::Post.shown_to_others.where(thread_id: id).where.not(number: 1).where.not(user_id:).exists?
  end

  # Once a thread is locked, only moderators can edit posts in it or reply to it.
  def accepts_edits_from?(user) = !locked? || Forum.moderator?(user)
  def accepts_replies_from?(user) = accepts_edits_from?(user)

  # Moderators can always rename a thread. Its author can while it is unlocked
  # and its opening post is neither flagged nor deleted.
  def title_editable_by?(user)
    return false if user.nil?
    return true if Forum.moderator?(user)

    user.id == user_id && !locked? && first_post.present? && !first_post.deleted? && !first_post.moderation_flagged?
  end

  # Jev checks a new title from the thread's author (Moderation::CheckReplacement).
  # If it flags the title, moderators decide on it as they do on a post, and
  # rejecting it puts the old title back.
  def moderation_type = :forum_thread_title
  def moderation_text = title
  def moderation_label = I18n.t("moderation.labels.forum_thread_title")
  def moderation_context = I18n.t("moderation.contexts.forum_thread_title", title: title_text)
  def moderation_url = Exercism::Routes.forum_thread_url(slug, self)
  def moderation_reject_consequence = :title_restored
  def moderation_restore_text!(text) = Forum::Thread::UpdateTitle.(self, text)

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
