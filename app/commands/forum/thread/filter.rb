# The threads that match the forum's filters, as one query. It lists only the
# threads in `user`'s lists (Forum::Thread.listed_for), so a bootcamp
# member's lists include the Bootcamp category, and a moderator's include the
# Moderators category. A signed-out visitor sees only the public categories, so
# their lists are the same for everyone and can be cached.
#
# The filters combine. A track is a Track, or GENERAL for threads about no
# track, and an exercise is one of the track's exercises. The mine filter
# takes any of "started", "involved" and "watching", and lists the threads
# that match any one of them. A locale lists a Translation language's threads. The status is "resolved" or "unresolved" (the old
# "solved" and "unsolved" still work). The unread and new filters are the personal lists. The mine, unread and new
# filters need a user.
class Forum::Thread::Filter
  include Mandate

  GENERAL = :general
  MINE = %w[started involved watching].freeze
  STATUSES = %w[resolved unresolved].freeze
  # What the forum called these statuses before it said "resolved". Old links use them.
  STATUS_ALIASES = { "solved" => "resolved", "unsolved" => "unresolved", "answered" => "resolved" }.freeze
  PERSONAL_FILTERS = %w[unread new].freeze

  initialize_with category: nil, track: nil, exercise: nil, locale: nil, user: nil, mine: [], status: nil, filter: nil

  # The status as the forum names it now, or nil if it isn't one.
  def self.normalize_status(status)
    status = status.to_s
    status = STATUS_ALIASES.fetch(status, status)
    status.presence_in(STATUSES)
  end

  def call
    threads = Forum::Thread.listed_for(user)
    # A parent category's list includes its subcategories' threads.
    threads = threads.where(category: [category, *category.subcategories]) if category
    threads = filter_by_track(threads)
    threads = threads.where(exercise_id: exercise.id) if exercise
    threads = threads.where(locale:) if locale
    threads = filter_by_mine(threads)
    threads = filter_by_status(threads)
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

  def filter_by_personal_list(threads)
    return threads if user.nil?

    case filter.to_s
    when "unread" then unread_threads(threads)
    when "new" then new_threads(threads)
    else threads
    end
  end

  def unread_threads(threads)
    threads.joins(:readings).
      where(forum_thread_readings: { user_id: user.id }).
      where(Forum::Thread.unread_sql(user))
  end

  def new_threads(threads)
    threads.where("forum_threads.created_at > ?", Forum::NEW_THREAD_PERIOD.ago).
      where.not(id: Forum::ThreadReading.where(user_id: user.id).select(:thread_id))
  end
end
