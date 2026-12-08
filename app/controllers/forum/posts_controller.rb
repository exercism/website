class Forum::PostsController < Forum::BaseController
  before_action :authenticate_user!
  before_action :ensure_onboarded!
  before_action -> { use_thread!(params[:id]) }

  def new
    render inertia_page: Inertia::Forum::NewReply.new(current_user, @thread, reply_to_number: params[:to])
  end
end
