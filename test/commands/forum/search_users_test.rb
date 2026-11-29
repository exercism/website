require "test_helper"

class Forum::SearchUsersTest < ActiveSupport::TestCase
  test "matches the start of handles, highest reputation first" do
    low = create :user, handle: "rubyist", reputation: 1
    high = create :user, handle: "rubyfan", reputation: 50
    create :user, handle: "notruby"
    create :user, handle: "rubydisabled", disabled_at: Time.current

    assert_equal [high, low], Forum::SearchUsers.("@ruby").to_a
  end

  test "escapes LIKE wildcards" do
    create :user, handle: "someone"

    assert_empty Forum::SearchUsers.("%").to_a
  end

  test "returns nothing for a blank query" do
    create :user

    assert_empty Forum::SearchUsers.(" ").to_a
  end
end
