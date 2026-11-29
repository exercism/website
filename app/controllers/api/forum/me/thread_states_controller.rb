class API::Forum::Me::ThreadStatesController < API::Forum::BaseController
  # The forum's front-end makes several of these reads on every page, so they
  # share one allowance in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_reads, max: 300, within: 1.minute
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  def index
    ids = params[:ids].to_s.split(",").map(&:to_i).select(&:positive?)
    states = ::Forum::Thread::RetrieveStatesForUser.(current_user, ids)

    render json: { thread_states: states.transform_keys(&:to_s) }
  end
end
