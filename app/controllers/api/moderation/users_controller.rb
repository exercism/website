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
      ::Moderation::DisableUser.(@user, current_user, reason: params[:reason], content: content_to_reject)
    end
  end

  def reverse
    return render_already_handled unless @user.disabled?

    decide I18n.t("moderation.messages.user_reversed", handle: @user.handle) do
      ::Moderation::UpdateUserStatus.(@user, :none, current_user, reason: params[:reason])
    end
  end

  private
  # The user's content that the moderator disabled them from, named by
  # content_type and content_id, if the moderator can open it.
  def content_to_reject
    klass = ::Moderation.content_classes.find { |content_class| content_class.name == params[:content_type].to_s }
    return nil unless klass

    unreadable = klass.moderation_unreadable_by(current_user)
    records = klass.where(klass.moderation_author_column => @user.id)
    records = records.where.not(id: unreadable.select(:id)) if unreadable
    records.find_by(id: params[:content_id].to_s)
  end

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
