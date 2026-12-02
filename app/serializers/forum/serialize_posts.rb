class Forum::SerializePosts
  include Mandate

  initialize_with :posts, :viewer

  def call = posts.map { |post| Forum::SerializePost.(post, viewer) }
end
