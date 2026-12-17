class Forum::Post::RetrieveReviewItemIds
  include Mandate

  initialize_with :posts, :viewer

  def call
    return {} unless Forum.moderator?(viewer)
    return {} if posts.empty?

    ModerationItem.open_items.where(subject: posts.to_a).group(:subject_id).minimum(:id)
  end
end
