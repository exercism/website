class Forum::PostsController < Forum::BaseController
  before_action :authenticate_user!
  before_action :ensure_onboarded!
  before_action -> { use_thread!(params[:id]) }

  def new
    return redirect_to forum_thread_path(@thread.slug, @thread) unless @thread.accepts_replies_from?(current_user)

    render inertia_page: Inertia::Forum::NewReply.new(current_user, @thread, reply_to_number: number_param(:to))
  end
end
