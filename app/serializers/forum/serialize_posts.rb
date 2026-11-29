class Forum::SerializePosts
  include Mandate

  initialize_with :posts

  def call = posts.map { |post| Forum::SerializePost.(post) }
end
