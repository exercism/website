class API::Moderation::ItemsController < API::Moderation::BaseController
  before_action :use_open_item!
  before_action :ensure_content_item!, only: %i[approve reject]
  before_action :ensure_user_item!, only: :dismiss

  def approve
    ::Moderation::UpdateContentStatus.(@item.subject, :approved, actor: current_user, reason: params[:reason])
    render_message "Approved that post."
  end

  def reject
    ::Moderation::UpdateContentStatus.(@item.subject, :rejected, actor: current_user, reason: params[:reason])
    render_message "Rejected that post."
  end

  def dismiss
    ::Moderation::DismissItem.(@item, current_user, reason: params[:reason])
    render_message "Dismissed that item."
  end

  private
  def use_open_item!
    @item = ModerationItem.find_by(id: params[:id])

    render_already_handled unless @item&.state_open?
  end

  def ensure_content_item!
    return unless @item.user_item?

    render_400(:moderation_item_about_user)
  end

  def ensure_user_item!
    return if @item.user_item?

    render_400(:moderation_item_about_post)
  end
end
