# A moderator approves a post that is waiting for Jev, from its thread. Others
# then see it, as they would once Jev passed it, and Jev's check leaves it alone.
class API::Forum::Posts::ApprovalsController < API::Forum::BaseController
  before_action :ensure_moderator!
  before_action :use_post!

  def create
    unless @post.moderation_status.to_sym.in?(::Forum::Post::AWAITING_CHECK_STATUSES)
      return render_error(409, :moderation_already_handled)
    end

    ::Moderation::UpdateContentStatus.(@post, :approved, actor: current_user)
    render json: { post: ::Forum::SerializePost.(@post.reload, current_user) }
  end
end
