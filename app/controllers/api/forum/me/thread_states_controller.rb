class API::Forum::Me::ThreadStatesController < API::Forum::BaseController
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  def index
    ids = params[:ids].to_s.split(",").map(&:to_i).select(&:positive?)
    states = ::Forum::Thread::RetrieveStatesForUser.(current_user, ids)

    render json: { thread_states: states.transform_keys(&:to_s) }
  end
end
