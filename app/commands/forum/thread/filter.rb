class Forum::Thread::Filter
  include Mandate

  GENERAL = :general
  MINE = %w[started involved watching].freeze
  STATUSES = %w[resolved unresolved].freeze
  # Accept the old status names, because old links still use them.
  STATUS_ALIASES = { "solved" => "resolved", "unsolved" => "unresolved", "answered" => "resolved" }.freeze
  PERSONAL_FILTERS = %w[unread new].freeze

  initialize_with category: nil, track: nil, exercise: nil, locale: nil, user: nil, mine: [], status: nil, filter: nil,
    watched: false

  def self.normalize_status(status)
    status = status.to_s
    status = STATUS_ALIASES.fetch(status, status)
    status.presence_in(STATUSES)
  end

  def call
    threads = Forum::Thread.listed_for(user)
    threads = threads.where(category: [category, *category.subcategories]) if category
    threads = filter_by_track(threads)
    threads = threads.where(exercise_id: exercise.id) if exercise
    threads = threads.where(locale:) if locale
    threads = filter_by_mine(threads)
    threads = filter_by_status(threads)
    threads = filter_by_watched(threads)
    filter_by_personal_list(threads)
  end

  private
  def filter_by_track(threads)
    return threads.where(track_id: nil) if track == GENERAL

    track ? threads.where(track_id: track.id) : threads
  end

  def filter_by_mine(threads)
    return threads if user.nil? || chosen_mine.empty?

    threads.where(chosen_mine.map { |name| "(#{send("#{name}_sql")})" }.join(" OR "), user_id: user.id)
  end

  memoize
  def chosen_mine = Array(mine).map(&:to_s) & MINE

  def started_sql = "forum_threads.user_id = :user_id"

  def involved_sql
    <<~SQL.squish
      EXISTS (SELECT 1 FROM forum_posts
        WHERE forum_posts.thread_id = forum_threads.id
          AND forum_posts.user_id = :user_id AND forum_posts.deleted_at IS NULL)
    SQL
  end

  def watching_sql
    <<~SQL.squish
      EXISTS (SELECT 1 FROM forum_thread_watches
        WHERE forum_thread_watches.thread_id = forum_threads.id
          AND forum_thread_watches.user_id = :user_id AND forum_thread_watches.watching = TRUE)
    SQL
  end

  def filter_by_status(threads)
    case self.class.normalize_status(status)
    when "resolved" then threads.resolved
    when "unresolved" then threads.unresolved
    else threads
    end
  end

  def filter_by_watched(threads)
    return threads if user.nil? || !watched

    muted = Forum::ThreadWatch.where(user:, watching: false).select(:thread_id)
    in_lists = Forum::CategoryWatch.where(user:).map { |watch| threads_in_list(watch) }.reduce(:or)
    in_lists = (in_lists || Forum::Thread.none).where.not(id: muted)

    threads.where(id: Forum::ThreadWatch.where(user:, watching: true).select(:thread_id)).
      or(threads.where(id: in_lists.select(:id)))
  end

  def threads_in_list(watch)
    threads = Forum::Thread.where(category: [watch.category, *watch.category.subcategories])
    threads = threads.where(track_id: nil) if watch.general?
    threads.where(watch.filter.except(:general))
  end

  def filter_by_personal_list(threads)
    return threads if user.nil?

    case filter.to_s
    when "unread" then threads.unread_for(user)
    when "new" then new_threads(threads)
    else threads
    end
  end

  def new_threads(threads)
    threads.where("forum_threads.created_at > ?", Forum::NEW_THREAD_PERIOD.ago).
      where.not(id: Forum::ThreadReading.where(user_id: user.id).select(:thread_id))
  end
end
