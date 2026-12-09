# Finds the open review item of each of these posts, in one query, so a
# moderator can approve or delete a post from its thread. Others get no items.
# If a post has several open items (several reports), we use the oldest one.
# Approving or rejecting it closes them all.
class Forum::Post::RetrieveReviewItemIds
  include Mandate

  initialize_with :posts, :viewer

  def call
    return {} unless Forum.moderator?(viewer)
    return {} if posts.empty?

    ModerationItem.open_items.where(subject: posts.to_a).group(:subject_id).minimum(:id)
  end
end
