require "test_helper"

class Moderation::BlockedDomainsControllerTest < ActionDispatch::IntegrationTest
  test "index: redirects maintainer admins" do
    sign_in!(create(:user, :maintainer_admin))

    get moderation_blocked_domains_path

    assert_redirected_to root_path
  end

  test "index: redirects maintainers" do
    sign_in!(create(:user, :maintainer))

    get moderation_blocked_domains_path

    assert_redirected_to root_path
  end

  test "index: moderators can see it" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user_block_domain, domain: "spam.example"

    get moderation_blocked_domains_path

    assert_response :success
    assert_select "td", text: "spam.example"
  end

  test "index: lists blocked domains" do
    sign_in!(create(:user, :admin))
    create :user_block_domain, domain: "spam.example"

    get moderation_blocked_domains_path

    assert_response :success
    assert_select "td", text: "spam.example"
  end

  test "create: blocks a normalised domain" do
    sign_in!(create(:user, :admin))

    post moderation_blocked_domains_path, params: { domain: " @Spam.Example " }

    assert_redirected_to moderation_blocked_domains_path
    assert User::BlockDomain.exists?(domain: "spam.example")
    assert_equal "spam.example is now blocked.", flash[:notice]
  end

  test "create: rejects a duplicate" do
    sign_in!(create(:user, :admin))
    create :user_block_domain, domain: "spam.example"

    post moderation_blocked_domains_path, params: { domain: "spam.example" }

    assert_redirected_to moderation_blocked_domains_path
    assert_equal "spam.example is already blocked.", flash[:alert]
    assert_equal 1, User::BlockDomain.count
  end

  test "create: rejects an invalid domain" do
    sign_in!(create(:user, :admin))

    post moderation_blocked_domains_path, params: { domain: "no dot" }

    assert_redirected_to moderation_blocked_domains_path
    assert flash[:alert].present?
    assert_equal 0, User::BlockDomain.count
  end

  test "create: redirects maintainer admins without changing anything" do
    sign_in!(create(:user, :maintainer_admin))

    post moderation_blocked_domains_path, params: { domain: "spam.example" }

    assert_redirected_to root_path
    assert_equal 0, User::BlockDomain.count
  end

  test "destroy: removes a domain" do
    sign_in!(create(:user, :admin))
    block_domain = create :user_block_domain, domain: "spam.example"

    delete moderation_blocked_domain_path(block_domain)

    assert_redirected_to moderation_blocked_domains_path
    refute User::BlockDomain.exists?(block_domain.id)
  end

  test "destroy: redirects maintainer admins without changing anything" do
    sign_in!(create(:user, :maintainer_admin))
    block_domain = create :user_block_domain, domain: "spam.example"

    delete moderation_blocked_domain_path(block_domain)

    assert_redirected_to root_path
    assert User::BlockDomain.exists?(block_domain.id)
  end
end
