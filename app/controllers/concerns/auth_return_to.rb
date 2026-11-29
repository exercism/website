# Keeps the auth_return_to param from the login and sign-up pages, so that
# the user comes back to where they started (such as a forum thread) after
# logging in, signing up with a password or GitHub, confirming their email
# and onboarding.
module AuthReturnTo
  extend ActiveSupport::Concern

  private
  def store_referer!
    location = User::DetermineAuthReturnLocation.(params[:auth_return_to], request)
    session[stored_location_key_for(:user)] = location if location
  end
end
