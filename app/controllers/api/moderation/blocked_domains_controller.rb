class API::Moderation::BlockedDomainsController < API::Moderation::BaseController
  def create
    block_domain = User::BlockDomain::Create.(params[:domain])
    render_message I18n.t("moderation.messages.domain_blocked", domain: block_domain.domain)
  rescue User::BlockDomain::Create::InvalidDomain => e
    render_400(:moderation_invalid_domain, message: e.message)
  end

  def destroy
    block_domain = User::BlockDomain.find_by(id: params[:id])
    return render_404(:moderation_domain_not_blocked) unless block_domain

    block_domain.destroy!
    render_message I18n.t("moderation.messages.domain_unblocked", domain: block_domain.domain)
  end
end
