# The threads that match the forum's filters, as one query. Restricted
# categories (staff-only ones, and ones for an audience such as the bootcamp)
# appear only when a caller asks for them, so the public result is the same
# for every visitor. Even then, the list has only the restricted categories
# that `user` can see.
#
# The filters combine. A track is a Track, or GENERAL for threads about no
# track, and an exercise is one of the track's exercises. The mine filter takes any of "started", "involved" and "watching", and
# lists the threads that match any one of them. The status is "solved" or
# "unsolved". The unread and new filters are
# the personal lists. The mine, unread and new filters need a user.
class Forum::Thread::Filter
  include Mandate

  GENERAL = :general
  MINE = %w[started involved watching].freeze
  STATUSES = %w[solved unsolved].freeze
  PERSONAL_FILTERS = %w[unread new].freeze

  initialize_with category: nil, track: nil, exercise: nil, include_restricted: false, user: nil, mine: [], status: nil, filter: nil

  def call
    threads = (include_restricted ? Forum::Thread.visible_to(user) : Forum::Thread.public_only).not_deleted
    threads = threads.where(category_id: category_ids) if category
    threads = filter_by_track(threads)
    threads = threads.where(exercise_id: exercise.id) if exercise
    threads = filter_by_mine(threads)
    threads = filter_by_status(threads)
    filter_by_personal_list(threads)
  end

  private
  # A parent category's list includes its subcategories' threads.
  def category_ids = [category.id, *category.subcategories.pluck(:id)]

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
    case status.to_s
    when "solved" then threads.resolved
    when "unsolved" then threads.unresolved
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

  # Deleted posts leave gaps in the numbers, so this looks for a post that
  # hasn't been deleted after the last one read.
  def unread_threads(threads)
    threads.joins(:readings).
      where(forum_thread_readings: { user_id: user.id }).
      where(<<~SQL.squish)
        EXISTS (
          SELECT 1 FROM forum_posts
          WHERE forum_posts.thread_id = forum_threads.id
            AND forum_posts.deleted_at IS NULL
            AND forum_posts.number > forum_thread_readings.last_read_post_number
        )
      SQL
  end

  def new_threads(threads)
    threads.where("forum_threads.created_at > ?", Forum::NEW_THREAD_PERIOD.ago).
      where.not(id: Forum::ThreadReading.where(user_id: user.id).select(:thread_id))
  end
end
