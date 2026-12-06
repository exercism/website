class Moderation::ReviewPostsController < Moderation::BaseController
  def index
    render_moderation_page "Moderation/ReviewPosts/Index", props: { posts: -> { posts } }
  end

  private
  def posts = Moderation::SerializePostsToCheck.(Moderation::RetrieveOpenItems.(:content).to_a)
end
