# A deliberately anonymous, CDN-cacheable endpoint returning a user's
# identity data (avatar, flair, reputation, profile existence).
#
# It exists so that these values - which change independently of any page
# they appear on - do not need to be baked into cached HTML.
#
# Nothing purges this endpoint, so the edge TTL is the floor on staleness
# anyway. The browser TTL therefore matches the edge TTL. In development and
# test, cache_public_action! sends no cache header, so changes show on reload.
#
# CRITICAL: this response must never carry a Set-Cookie header, or Cloudflare
# will refuse to cache it. Hence the session being skipped explicitly below,
# on top of ApplicationController's skip_empty_session_cookie.
class API::Users::PublicController < API::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :store_session_variables
  skip_before_action :rate_limit_for_user!
  skip_after_action :set_user_id_cookie

  # Nothing in this payload is translated, and a shared edge copy is the point.
  skip_after_action :set_locale_vary_header

  before_action :skip_session!

  def show
    user = User.find_by(handle: params[:handle])
    return render_404(:user_not_found) if user.blank?

    cache_public_action!(edge_ttl: 1.hour, browser_ttl: 1.hour)
    render json: SerializePublicUser.(user)
  end

  private
  def skip_session!
    request.session_options[:skip] = true
  end
end
