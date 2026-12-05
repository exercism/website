# The posts feed that the forum's automation polls. It returns the posts with an
# id greater than `since`, oldest first, in the threads the user can see.
# Whoever calls it passes the last id they saw to get the next page. With
# `edited_since`, only posts edited after that time come back, and the same ids
# still page through them.
class Forum::Post::RetrieveFeed
  include Mandate

  MAX_LIMIT = 100

  initialize_with :user, since: 0, edited_since: nil, limit: MAX_LIMIT

  def call
    posts = Forum::Post.visible_to(user).where("forum_posts.id > ?", since.to_i)
    posts = posts.where("forum_posts.edited_at > ?", edited_since) if edited_since
    posts.includes({ thread: [{ category: :parent }, :track, :exercise] }, :reply_to_post, { user: :profile }).
      order(:id).limit(capped_limit)
  end

  private
  def capped_limit = limit.to_i.clamp(1, MAX_LIMIT)
end
