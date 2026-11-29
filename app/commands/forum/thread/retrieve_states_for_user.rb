# Returns { thread_id => { last_read_post_number:, unread_count:, is_new: } }.
class Forum::Thread::RetrieveStatesForUser
  include Mandate

  initialize_with :user, :thread_ids

  def call
    readings = Forum::ThreadReading.where(user_id: user.id, thread_id: threads.map(&:id)).index_by(&:thread_id)

    threads.to_h do |thread|
      reading = readings[thread.id]
      [thread.id, {
        last_read_post_number: reading&.last_read_post_number,
        unread_count: thread.unread_count_for(reading),
        is_new: thread.new_for_user?(reading)
      }]
    end
  end

  private
  memoize
  def threads
    scope = Forum.staff?(user) ? Forum::Thread.all : Forum::Thread.public_only
    scope.where(id: Array(thread_ids).first(MAX_IDS)).select(:id, :posts_count, :created_at).to_a
  end

  MAX_IDS = 100
  private_constant :MAX_IDS
end
