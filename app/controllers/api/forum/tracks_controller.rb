# The tracks that the forum's track pickers offer. The pages don't send them,
# and React fetches them once a picker is on the screen (ForumTracks). The list
# is the same for everyone, so browsers keep it for 12 hours and Cloudflare
# keeps it for 10 minutes. Cloudflare takes nearly all of the traffic, so the
# server doesn't keep a copy of its own.
class API::Forum::TracksController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  skip_before_action :disable_caching!

  # The list is the same for everyone, so the response must not vary on the
  # locale header, and must carry no cookie, or Cloudflare and browsers would
  # keep a copy for each variation or refuse to keep one.
  skip_before_action :store_session_variables
  skip_before_action :rate_limit_for_user!
  skip_after_action :set_user_id_cookie
  skip_after_action :set_locale_vary_header
  before_action :skip_session!

  def index
    expires_in 12.hours, public: true, "s-maxage": 10.minutes.to_i
    render json: { tracks: ::Forum::RetrieveTracks.() }
  end

  private
  def skip_session!
    request.session_options[:skip] = true
  end
end
