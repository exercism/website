# Returns { thread_id => { last_read_post_number:, unread_count:, is_new: } }.
class Forum::Thread::RetrieveStatesForUser
  include Mandate

  initialize_with :user, :thread_ids

  def call
    threads.to_h do |thread|
      reading = readings[thread.id]
      [thread.id, {
        last_read_post_number: reading&.last_read_post_number,
        unread_count: unread_counts.fetch(thread.id, 0),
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

  # Deleted posts leave gaps in the numbers, so the unread posts are counted,
  # and only the ones the user sees (Forum::Post.listed_for).
  memoize
  def unread_counts
    Forum::Post.not_deleted.listed_for(user).
      joins("INNER JOIN forum_thread_readings ON forum_thread_readings.thread_id = forum_posts.thread_id").
      where(forum_thread_readings: { user_id: user.id }, thread_id: readings.keys).
      where("forum_posts.number > forum_thread_readings.last_read_post_number").
      group(:thread_id).
      count
  end

  MAX_IDS = 100
  private_constant :MAX_IDS
end
