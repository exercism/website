# Records how far through a thread the user has read. The number only moves
# forwards, so reading an old post again does not mark later posts unread.
class Forum::Thread::UpdateReading
  include Mandate

  initialize_with :thread, :user, :post_number

  def call
    reading = Forum::ThreadReading.create_or_find_by!(user:, thread:) { |r| r.last_read_post_number = number }
    # A thread's views are the number of signed-in people who have opened it.
    Forum::Thread.where(id: thread.id).update_all("views_count = views_count + 1") if reading.previously_new_record?
    return reading if reading.last_read_post_number >= number

    Forum::ThreadReading.where(id: reading.id).
      where("last_read_post_number < ?", number).
      update_all(last_read_post_number: number, updated_at: Time.current)
    reading.reload
  end

  private
  def number = post_number.to_i.clamp(0, thread.last_post_number)
end
