module Auth
  class SessionsController < Devise::SessionsController
    skip_before_action :authenticate_user!
    skip_before_action :ensure_onboarded!
    # Prepended so that Devise sends a visitor who is already signed in to
    # the stored location (see require_no_authentication).
    prepend_before_action :store_referer!, only: [:new]

    include Devise::Controllers::Rememberable
    include AuthReturnTo

    rescue_from ActionController::InvalidAuthenticityToken, with: :handle_csrf_failure

    # The forum's front-end logs out with fetch, and has no authenticity
    # token to send. The session cookie is SameSite=Lax, so a cross-site
    # request carries no session to log out, and a cross-site fetch with
    # DELETE needs a CORS preflight that we refuse.
    skip_before_action :verify_authenticity_token, if: -> { action_name == "destroy" && request.format.json? }

    def create
      super do |user|
        remember_me(user)
      end
    rescue BCrypt::Errors::InvalidHash
      set_flash_message(:alert, :invalid_hash) if is_navigational_format?

      redirect_to new_user_session_path
    end

    private
    # Devise can stop the action before the after_actions run (for example,
    # if the user is already signed out), so the presence cookie is deleted
    # here. A logout from fetch always gets an empty 204, whether or not the
    # session was still alive, so the client can treat both the same way.
    def respond_to_on_destroy(non_navigational_status: :no_content)
      delete_user_id_cookie!
      non_navigational_status = :no_content if request.format.json?

      super
    end

    def handle_csrf_failure
      set_flash_message(:alert, :csrf_failure) if is_navigational_format?
      redirect_to new_user_session_path
    end
  end
end
