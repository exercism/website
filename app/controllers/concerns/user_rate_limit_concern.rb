module UserRateLimitConcern
  extend ActiveSupport::Concern
  extend Mandate::Memoize

  class_methods do
    # Gives some actions their own allowance per user, counted separately
    # from the site-wide one, for example:
    #   rate_limit_for_user :uploaded_images, max: 20, within: 10.minutes, only: :create
    def rate_limit_for_user(name, max:, within:, **options)
      before_action(**options) { enforce_rate_limit_for_user!(name, max:, within:) }
    end
  end

  # Trusted users get a higher site-wide allowance. The checks come first, so
  # that a Devise page (such as signing in) never loads the current user.
  def rate_limit_for_user!
    return if devise_controller?
    return unless user_signed_in?

    enforce_rate_limit_for_user!(nil, max: 60 * User::DetermineRateLimitMultiplier.(user: current_user), within: 1.minute)
  end

  private
  def enforce_rate_limit_for_user!(name, max:, within:)
    return if devise_controller?
    return unless user_signed_in?

    key = ["rate-limit", name, current_user.id].compact.join(":")
    count = Rails.cache.increment(key, 1, expires_in: within)
    return unless count && count > max

    render_rate_limited!
  end

  def render_rate_limited!
    if (request.xhr? && !turbo_frame_request?) || controller_path.starts_with?("api/")
      head :too_many_requests
    else
      @status_code = 429
      @error_title = "You've gone too fast!"
      @errror_message = ""
      render template: "errors/too_many_requests", status: :too_many_requests
    end
  end
end
