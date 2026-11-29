# The signed-in thread lists: threads with posts the user has not read yet,
# and new threads they have not opened.
class Forum::Thread::RetrieveForUser
  include Mandate

  initialize_with :user, :filter, page: 1, per: Forum::Thread::PER_PAGE

  def call
    threads = visible_threads.includes(:category, :tags, user: :profile, last_post_user: :profile)
    threads = filter.to_s == "new" ? new_threads(threads) : unread_threads(threads)
    threads.latest_first.page(page).per(per)
  end

  private
  def visible_threads = Forum.staff?(user) ? Forum::Thread.all : Forum::Thread.public_only

  def unread_threads(threads)
    threads.joins(:readings).
      where(forum_thread_readings: { user_id: user.id }).
      where("forum_threads.posts_count > forum_thread_readings.last_read_post_number")
  end

  def new_threads(threads)
    threads.where("forum_threads.created_at > ?", Forum::NEW_THREAD_PERIOD.ago).
      where.not(id: Forum::ThreadReading.where(user_id: user.id).select(:thread_id))
  end
end
