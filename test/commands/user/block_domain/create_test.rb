require "test_helper"

class User::BlockDomain::CreateTest < ActiveSupport::TestCase
  test "creates a normalised domain" do
    block_domain = User::BlockDomain::Create.("  @Example.COM ")

    assert_equal "example.com", block_domain.domain
    assert block_domain.persisted?
  end

  test "rejects a duplicate" do
    create :user_block_domain, domain: "example.com"

    error = assert_raises(User::BlockDomain::Create::InvalidDomain) { User::BlockDomain::Create.("EXAMPLE.com") }

    assert_equal "example.com is already blocked.", error.message
    assert_equal 1, User::BlockDomain.count
  end

  test "rejects a domain with spaces" do
    assert_raises(User::BlockDomain::Create::InvalidDomain) { User::BlockDomain::Create.("exa mple.com") }
  end

  test "rejects a domain without a dot" do
    assert_raises(User::BlockDomain::Create::InvalidDomain) { User::BlockDomain::Create.("localhost") }
  end

  test "rejects a blank domain" do
    assert_raises(User::BlockDomain::Create::InvalidDomain) { User::BlockDomain::Create.("  ") }
  end
end
