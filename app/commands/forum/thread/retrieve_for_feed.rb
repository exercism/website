class Forum::Thread::RetrieveForFeed
  include Mandate

  initialize_with :user, :filters

  def call
    Forum::Thread::Filter.(user:, **filters).
      where(id: readable_opening_posts.select(:thread_id)).
      includes(first_post: :user).
      # Order by id, because imported threads kept Discourse's ids, so id order is creation order.
      order(id: :desc).limit(Forum::FEED_LENGTH)
  end

  private
  def readable_opening_posts = Forum::Post.where(number: 1).not_deleted.where(Forum::Post.readable_by_sql(user))
end
