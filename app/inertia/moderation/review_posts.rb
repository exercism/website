# The queue of flagged posts for moderators to review
# (pages/Moderation/ReviewPosts/Index.tsx)
class Inertia::Moderation::ReviewPosts < Inertia::Moderation::Page
  component "Moderation/ReviewPosts/Index"

  def props = { **super, posts: computed { posts } }

  private
  def posts = Moderation::SerializePostsToCheck.(Moderation::RetrieveOpenItems.(:content, moderator: user).to_a)
end
