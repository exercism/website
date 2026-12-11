# Returns { thread_id => { last_read_post_number:, unread_count:, has_newer_posts:, is_new: } }.
#
# A thread with posts after the user's reading opens at the first of them
# (has_newer_posts), whether or not they watch it. Only a thread that is
# unread for them (Forum::Thread.unread_for) shows how many posts they haven't
# read (unread_count).
class Forum::Thread::RetrieveStatesForUser
  include Mandate

  initialize_with :user, :thread_ids

  def call
    threads.to_h do |thread|
      reading = readings[thread.id]
      newer = newer_post_counts.fetch(thread.id, 0)
      [thread.id, {
        last_read_post_number: reading&.last_read_post_number,
        unread_count: watched_thread_ids.include?(thread.id) ? newer : 0,
        has_newer_posts: newer.positive?,
        is_new: thread.new_for_user?(reading)
      }]
    end
  end

  private
  memoize
  def threads
    Forum::Thread.visible_to(user).where(id: Array(thread_ids).first(MAX_IDS)).select(:id, :created_at).to_a
  end

  memoize
  def readings = Forum::ThreadReading.where(user_id: user.id, thread_id: threads.map(&:id)).index_by(&:thread_id)

  memoize
  def watched_thread_ids
    Forum::ThreadWatch.watching.where(user_id: user.id, thread_id: readings.keys).pluck(:thread_id).to_set
  end

  # Deleted posts leave gaps in the numbers, so the posts after the reading are
  # counted. Members count the posts everyone sees, as their unread list does
  # (Forum::Thread.newer_than_reading_sql), and moderators every post.
  memoize
  def newer_post_counts
    Forum::Post.not_deleted.listed_for(Forum.moderator?(user) ? user : nil).
      joins("INNER JOIN forum_thread_readings ON forum_thread_readings.thread_id = forum_posts.thread_id").
      where(forum_thread_readings: { user_id: user.id }, thread_id: readings.keys).
      where("forum_posts.number > forum_thread_readings.last_read_post_number").
      group(:thread_id).
      count
  end

  MAX_IDS = 100
  private_constant :MAX_IDS
end
