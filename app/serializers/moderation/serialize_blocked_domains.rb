class Moderation::SerializeBlockedDomains
  include Mandate

  initialize_with :block_domains

  def call
    block_domains.map do |block_domain|
      {
        id: block_domain.id,
        domain: block_domain.domain,
        blocked_at: block_domain.created_at.iso8601,
        links: { remove: Exercism::Routes.api_moderation_blocked_domain_path(block_domain) }
      }
    end
  end
end
