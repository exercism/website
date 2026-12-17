# The newest posts that the user can read, for an RSS feed: in one thread, or
# across the forum. With watched, only the posts in the threads the user
# watches and in the lists they watch (see Forum::Thread::Filter). A post
# shown to the user as a placeholder, such as one being checked, is left out.
class Forum::Post::RetrieveForFeed
  include Mandate

  initialize_with :user, thread: nil, watched: false

  def call
    Forum::Post.where(thread_id: threads.select(:id)).listed_for(user).not_deleted.
      where(Forum::Post.readable_by_sql(user)).
      includes(:user, :thread).
      order(id: :desc).limit(Forum::FEED_LENGTH)
  end

  private
  def threads
    threads = Forum::Thread::Filter.(user:, watched:)
    thread ? threads.where(id: thread.id) : threads
  end
end
