# The list of email domains blocked from signing up
# (pages/Moderation/BlockedDomains/Index.tsx)
class Inertia::Moderation::BlockedDomains < Inertia::Moderation::Page
  component "Moderation/BlockedDomains/Index"

  def props
    {
      **super,
      domains: computed { Moderation::SerializeBlockedDomains.(User::BlockDomain.order(:domain)) },
      links: { block: helpers.api_moderation_blocked_domains_path }
    }
  end
end
