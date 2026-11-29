# Tells the forum's front-end who is signed in. It reads only the session
# (Devise's session and remember-me cookies), and returns 401 without one.
#
# It skips the onboarding check, so a user who has not onboarded gets their
# details with onboarded: false and can be sent to the onboarding page.
class API::Users::CurrentController < API::BaseController
  # The forum's front-end makes several of these reads on every page, so they
  # share one allowance in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_reads, max: 300, within: 1.minute
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  prepend_before_action :disable_caching!

  def show
    return render_401 unless user_signed_in?

    render json: { user: SerializeCurrentUser.(current_user) }
  end

  private
  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end
end
