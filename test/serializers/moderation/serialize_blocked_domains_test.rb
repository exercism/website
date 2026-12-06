require "test_helper"

class Moderation::SerializeBlockedDomainsTest < ActiveSupport::TestCase
  test "serializes each blocked domain with the link that removes it" do
    block_domain = create :user_block_domain, domain: "spam.example"

    expected = [{
      id: block_domain.id,
      domain: "spam.example",
      blocked_at: block_domain.created_at.iso8601,
      links: { remove: "/api/v2/moderation/blocked_domains/#{block_domain.id}" }
    }]
    assert_equal expected, Moderation::SerializeBlockedDomains.(User::BlockDomain.all)
  end
end
