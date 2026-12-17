class API::Moderation::ItemsController < API::Moderation::BaseController
  before_action :use_open_item!
  before_action :ensure_content_item!, only: %i[approve reject]
  before_action :ensure_user_item!, only: :dismiss

  def approve
    return approve_replacement if @item.replacement?

    ::Moderation::ApprovePost.(@item.subject, current_user, reason: params[:reason])
    render_message I18n.t("moderation.messages.post_approved")
  end

  def reject
    return reject_replacement if @item.replacement?

    ::Moderation::UpdateContentStatus.(@item.subject, :rejected, actor: current_user, reason: params[:reason])
    render_message I18n.t("moderation.messages.post_rejected")
  end

  def dismiss
    ::Moderation::DismissItem.(@item, current_user, reason: params[:reason])
    render_message I18n.t("moderation.messages.item_dismissed")
  end

  private
  def approve_replacement
    ::Moderation::ApproveReplacement.(@item, current_user, reason: params[:reason])
    render_message I18n.t("moderation.messages.edit_approved")
  end

  def reject_replacement
    ::Moderation::RejectReplacement.(@item, current_user, reason: params[:reason])
    render_message I18n.t("moderation.messages.edit_rejected")
  end

  def use_open_item!
    @item = ModerationItem.readable_by(current_user).find_by(id: params[:id])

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
