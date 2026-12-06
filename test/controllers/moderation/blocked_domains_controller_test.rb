require "test_helper"

class Moderation::BlockedDomainsControllerTest < ActionDispatch::IntegrationTest
  test "redirects if not signed in" do
    get moderation_blocked_domains_path

    assert_response :redirect
  end

  test "redirects regular users, staff, maintainers and maintainer admins" do
    [create(:user), create(:user, :staff), create(:user, :maintainer), create(:user, :maintainer_admin)].each do |user|
      sign_in!(user)

      get moderation_blocked_domains_path

      assert_redirected_to root_path
    end
  end

  test "renders the Inertia page with the admin sidebar for admins and moderators" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_blocked_domains_path

      assert_response :success
      assert_inertia_component "Moderation/BlockedDomains/Index"
      assert_select "link[rel=stylesheet][href*=admin]"
      selected = inertia.props[:adminNav][:groups].flat_map { |group| group[:items] }.select { |item| item[:isSelected] }
      assert_equal ["Blocked domains"], selected.pluck(:title)
    end
  end

  test "lists the blocked domains in order, with the links to block and remove" do
    sign_in!(create(:user, roles: [:moderator]))
    spam = create :user_block_domain, domain: "spam.example"
    casino = create :user_block_domain, domain: "casino.example"

    get moderation_blocked_domains_path

    assert_inertia_props(
      domains: [
        {
          id: casino.id,
          domain: "casino.example",
          blockedAt: casino.created_at.iso8601,
          links: { remove: api_moderation_blocked_domain_path(casino) }
        },
        {
          id: spam.id,
          domain: "spam.example",
          blockedAt: spam.created_at.iso8601,
          links: { remove: api_moderation_blocked_domain_path(spam) }
        }
      ],
      links: { block: "/api/v2/moderation/blocked_domains" }
    )
  end
end
