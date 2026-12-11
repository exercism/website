class Forum::SerializeFeedPosts
  include Mandate

  initialize_with :posts, :viewer

  def call
    review_item_ids = Forum::Post::RetrieveReviewItemIds.(posts, viewer)
    posts.map { |post| Forum::SerializeFeedPost.(post, viewer, review_item_ids:) }
  end
end
