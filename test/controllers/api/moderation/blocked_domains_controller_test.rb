require_relative '../base_test_case'

class API::Moderation::BlockedDomainsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_moderation_blocked_domains_path, method: :post
  guard_incorrect_token! :api_moderation_blocked_domain_path, args: 1, method: :delete

  setup { setup_user(create(:user, roles: [:moderator])) }

  test "refuses users who are not moderators" do
    setup_user(create(:user, :maintainer_admin))

    post api_moderation_blocked_domains_path, params: { domain: "spam.example" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal 0, User::BlockDomain.count
  end

  test "create blocks a domain" do
    post api_moderation_blocked_domains_path, params: { domain: " Spam.Example " }, headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ message: "spam.example is now blocked." })
    assert User::BlockDomain.exists?(domain: "spam.example")
  end

  test "create explains why a domain can't be blocked" do
    create :user_block_domain, domain: "spam.example"

    { "not a domain" => "Enter a domain such as example.com.", "spam.example" => "spam.example is already blocked." }.
      each do |domain, message|
      post api_moderation_blocked_domains_path, params: { domain: }, headers: @headers, as: :json

      assert_response :bad_request
      assert_json_response({ error: { type: "moderation_invalid_domain", message: } })
    end
    assert_equal 1, User::BlockDomain.count
  end

  test "destroy stops blocking a domain" do
    block_domain = create :user_block_domain, domain: "spam.example"

    delete api_moderation_blocked_domain_path(block_domain), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ message: "spam.example is no longer blocked." })
    assert_equal 0, User::BlockDomain.count
  end

  test "destroy says when the domain is no longer blocked" do
    delete api_moderation_blocked_domain_path(0), headers: @headers, as: :json

    assert_response :not_found
    assert_json_response({ error: { type: "moderation_domain_not_blocked", message: "That domain is no longer blocked." } })
  end
end
