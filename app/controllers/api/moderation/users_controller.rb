class API::Moderation::UsersController < API::Moderation::BaseController
  before_action :use_user!

  def create = disable

  def approve
    return render_already_handled if @user.moderation_approved?

    decide I18n.t("moderation.messages.user_approved", handle: @user.handle) do
      ::Moderation::ApproveUser.(@user, current_user, reason: params[:reason])
    end
  end

  def disable
    return render_already_handled if @user.disabled?

    decide I18n.t("moderation.messages.user_disabled", handle: @user.handle) do
      ::Moderation::UpdateUserStatus.(@user, :disabled, current_user, reason: params[:reason])
    end
  end

  def reverse
    return render_already_handled unless @user.disabled?

    decide I18n.t("moderation.messages.user_reversed", handle: @user.handle) do
      ::Moderation::UpdateUserStatus.(@user, :none, current_user, reason: params[:reason])
    end
  end

  private
  def use_user!
    @user = User.find_by(handle: params[:handle].to_s.strip)

    render_404(:moderation_user_not_found) unless @user
  end

  def decide(message)
    yield
    render_message message
  rescue User::CannotBeRestrictedError => e
    render_400(:moderation_user_cannot_be_restricted, message: e.message)
  end
end
