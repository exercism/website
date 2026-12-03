class Moderation::ItemsController < Moderation::BaseController
  before_action :use_item

  def approve
    Moderation::SetContentStatus.(@item.subject, :approved, current_user, reason: params[:reason])
    redirect_to moderation_users_path, notice: "Approved that post."
  end

  def reject
    Moderation::SetContentStatus.(@item.subject, :rejected, current_user, reason: params[:reason])
    redirect_to moderation_users_path, notice: "Rejected that post."
  end

  def dismiss
    Moderation::DismissItem.(@item, current_user, reason: params[:reason])
    redirect_to moderation_users_path, notice: "Dismissed that item."
  end

  private
  def use_item
    @item = ModerationItem.find_by(id: params[:id])
    return redirect_to moderation_users_path, alert: "That item no longer exists." unless @item
    return redirect_to moderation_users_path, alert: "That item is already decided." unless @item.state_open?
    return unless %w[approve reject].include?(action_name) && @item.user_item?

    redirect_to moderation_users_path, alert: "Approve or disable the user instead."
  end
end
