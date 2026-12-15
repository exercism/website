# The newest threads in a list, for its RSS feed, with the list's filters (see
# Forum::Thread::Filter). Each item shows the opening post, so a thread whose
# opening post the user can't read, such as one being checked or deleted, is
# left out. Imported threads kept Discourse's ids, which it gave out in order,
# so the newest threads have the highest ids.
class Forum::Thread::RetrieveForFeed
  include Mandate

  initialize_with :user, :filters

  def call
    Forum::Thread::Filter.(user:, **filters).
      where(id: readable_opening_posts.select(:thread_id)).
      includes(first_post: :user).
      order(id: :desc).limit(Forum::FEED_LENGTH)
  end

  private
  def readable_opening_posts = Forum::Post.where(number: 1).not_deleted.where(Forum::Post.readable_by_sql(user))
end
