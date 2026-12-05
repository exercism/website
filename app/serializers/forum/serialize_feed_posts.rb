class Forum::SerializeFeedPosts
  include Mandate

  initialize_with :posts, :viewer

  def call = posts.map { |post| Forum::SerializeFeedPost.(post, viewer) }
end
