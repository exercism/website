class Forum::PostsController < Forum::BaseController
  before_action :authenticate_user!
  before_action :ensure_onboarded!
  before_action -> { use_thread!(params[:id]) }

  def new
    reply_to = @thread.posts.not_deleted.includes(:user).find_by(number: params[:to]) if params[:to].present?

    render_inertia "Forum/Posts/New", props: {
      meta: forum_meta("Reply"),
      thread: Forum::SerializeThread.(@thread),
      reply_to: reply_to && { id: reply_to.id, number: reply_to.number, handle: reply_to.user.handle },
      draft: reply_draft
    }
  end
end
