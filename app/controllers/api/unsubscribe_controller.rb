# Mail providers send RFC 8058 one-click unsubscribes here with no session,
# so the token in the URL is the only authentication.
class API::UnsubscribeController < API::BaseController
  skip_before_action :authenticate_user!

  def create
    return render_404 unless communication_preferences

    User::UpdateCommunicationPreference.(communication_preferences.user, params[:key], false)
    head :ok
  rescue InvalidCommunicationPreferenceKeyError
    render_404
  end

  private
  def communication_preferences
    return if params[:token].blank?

    @communication_preferences ||= User::CommunicationPreferences.find_by(token: params[:token])
  end
end
