class Forum::Post::RetrieveFeed
  include Mandate

  MAX_LIMIT = 100
  # Hold back the newest posts for this long, because posts can commit out of id order,
  # and the cursor would otherwise pass a post before it had committed.
  SETTLE_TIME = 1.minute

  initialize_with :user, since: 0, edited_since: nil, limit: MAX_LIMIT

  def call
    posts = self.class.settled_posts(user).where("forum_posts.id > ?", since.to_i)
    posts = posts.where("forum_posts.edited_at > ?", edited_since) if edited_since
    posts.includes({ thread: %i[track exercise] }, { reply_to_post: :user }, { user: :profile }).
      order(:id).limit(capped_limit)
  end

  def self.settled_posts(user) = Forum::Post.visible_to(user).where("forum_posts.created_at <= ?", SETTLE_TIME.ago)

  private
  def capped_limit = limit.to_i.clamp(1, MAX_LIMIT)
end
