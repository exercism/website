class Forum::Post::RetrieveLatestFeedId
  include Mandate

  initialize_with :user

  def call = Forum::Post::RetrieveFeed.settled_posts(user).maximum(:id) || 0
end
