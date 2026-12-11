# The highest post id the user's feed would return now, so the automation can
# start reading from now without paging through the forum's history. Posts in
# the feed's settle time aren't counted, so the feed still returns them later.
class Forum::Post::RetrieveLatestFeedId
  include Mandate

  initialize_with :user

  def call = Forum::Post::RetrieveFeed.settled_posts(user).maximum(:id) || 0
end
