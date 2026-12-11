# The posts feed that the forum's automation polls. It returns the posts with an
# id greater than `since`, oldest first, in the threads the user can see.
# Whoever calls it passes the last id they saw to get the next page. With
# `edited_since`, only posts edited after that time come back, and the same ids
# still page through them.
#
# Postgres hands out ids when posts are inserted, but other readers only see a
# post once its transaction commits, which can be after a post with a higher id
# has committed. If the feed returned that higher id first, the caller's cursor
# would pass the lower one and it would never come back. So the feed holds back
# the posts written in the last minute, by which time any earlier ones have
# committed.
class Forum::Post::RetrieveFeed
  include Mandate

  MAX_LIMIT = 100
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
