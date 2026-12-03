class Moderation::ItemsController < Moderation::BaseController
  before_action :use_item

  def approve
    Moderation::UpdateContentStatus.(@item.subject, :approved, actor: current_user, reason: params[:reason])
    return_to_page moderation_review_posts_path, notice: "Approved that post."
  end

  def reject
    Moderation::UpdateContentStatus.(@item.subject, :rejected, actor: current_user, reason: params[:reason])
    return_to_page moderation_review_posts_path, notice: "Rejected that post."
  end

  def dismiss
    Moderation::DismissItem.(@item, current_user, reason: params[:reason])
    return_to_page moderation_review_users_path, notice: "Dismissed that item."
  end

  private
  def use_item
    @item = ModerationItem.find_by(id: params[:id])
    return return_to_page(fallback_path, alert: "That item no longer exists.") unless @item
    return return_to_page(fallback_path, alert: "That item is already decided.") unless @item.state_open?

    wrong_kind = wrong_kind_message
    return_to_page fallback_path, alert: wrong_kind if wrong_kind
  end

  def fallback_path = @item&.user_item? ? moderation_review_users_path : moderation_review_posts_path

  def wrong_kind_message
    if @item.user_item?
      "Approve or disable the user instead." if %w[approve reject].include?(action_name)
    elsif action_name == "dismiss"
      "Approve or reject the post instead."
    end
  end
end
