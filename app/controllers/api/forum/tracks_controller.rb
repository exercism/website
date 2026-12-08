# The tracks that the forum's track pickers offer. The pages don't send them,
# and React fetches them once a picker is on the screen (ForumTracks). The list
# is the same for everyone, so Cloudflare and browsers can keep it for ten
# minutes, and the server keeps its own copy (Forum::RetrieveTracks).
class API::Forum::TracksController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  skip_before_action :disable_caching!

  def index
    expires_in 10.minutes, public: true, "s-maxage": 10.minutes.to_i
    render json: { tracks: ::Forum::RetrieveTracks.() }
  end
end
