class Moderation::BlockedDomainsController < Moderation::BaseController
  def index
    render_moderation_page "Moderation/BlockedDomains/Index", props: {
      domains: -> { Moderation::SerializeBlockedDomains.(User::BlockDomain.order(:domain)) },
      links: { block: api_moderation_blocked_domains_path }
    }
  end
end
