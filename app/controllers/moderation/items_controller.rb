class Moderation::ItemsController < Moderation::BaseController
  before_action :use_item

  def approve
    Moderation::UpdateContentStatus.(@item.subject, :approved, current_user, reason: params[:reason])
    redirect_to moderation_users_path, notice: "Approved that post."
  end

  def reject
    Moderation::UpdateContentStatus.(@item.subject, :rejected, current_user, reason: params[:reason])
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

    wrong_kind = wrong_kind_message
    redirect_to moderation_users_path, alert: wrong_kind if wrong_kind
  end

  def wrong_kind_message
    if @item.user_item?
      "Approve or disable the user instead." if %w[approve reject].include?(action_name)
    elsif action_name == "dismiss"
      "Approve or reject the post instead."
    end
  end
end
