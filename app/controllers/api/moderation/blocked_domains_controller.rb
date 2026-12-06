class API::Moderation::BlockedDomainsController < API::Moderation::BaseController
  def create
    block_domain = User::BlockDomain::Create.(params[:domain])
    render_message "#{block_domain.domain} is now blocked."
  rescue User::BlockDomain::Create::InvalidDomain => e
    render_400(:moderation_invalid_domain, message: e.message)
  end

  def destroy
    block_domain = User::BlockDomain.find_by(id: params[:id])
    return render_404(:moderation_domain_not_blocked) unless block_domain

    block_domain.destroy!
    render_message "#{block_domain.domain} is no longer blocked."
  end
end
