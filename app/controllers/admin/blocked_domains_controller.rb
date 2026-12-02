class Admin::BlockedDomainsController < Admin::BaseController
  before_action :ensure_admin!

  def index
    @domains = User::BlockDomain.order(:domain)
  end

  def create
    block_domain = User::BlockDomain::Create.(params[:domain])
    redirect_to admin_blocked_domains_path, notice: "#{block_domain.domain} is now blocked."
  rescue User::BlockDomain::Create::InvalidDomain => e
    redirect_to admin_blocked_domains_path, alert: e.message
  end

  def destroy
    block_domain = User::BlockDomain.find_by(id: params[:id])
    return redirect_to admin_blocked_domains_path, alert: "That domain is no longer blocked." unless block_domain

    block_domain.destroy!
    redirect_to admin_blocked_domains_path, notice: "#{block_domain.domain} is no longer blocked."
  end
end
