require "test_helper"

class Forum::SearchUsersTest < ActiveSupport::TestCase
  test "matches the start of handles, highest reputation first" do
    low = create :user, handle: "rubyist", reputation: 1
    high = create :user, handle: "rubyfan", reputation: 50
    create :user, handle: "notruby"
    create :user, handle: "rubydisabled", moderation_status: :disabled

    assert_equal [high, low], Forum::SearchUsers.("@ruby").to_a
  end

  test "includes the system user but not the ghost user" do
    system_user = create :user, :system, handle: "exercism-agent"
    create :user, :ghost, handle: "exercism-ghost"

    assert_equal [system_user], Forum::SearchUsers.("@exercism").to_a
  end

  test "escapes LIKE wildcards" do
    create :user, handle: "someone"

    assert_empty Forum::SearchUsers.("%").to_a
  end

  test "returns nothing for a blank query" do
    create :user

    assert_empty Forum::SearchUsers.(" ").to_a
  end

  test "uses the handle prefix index" do
    assert_includes query_plan(Forum::SearchUsers.("ruby")), "index_users_on_lower_handle_pattern"
  end

  private
  def query_plan(relation)
    User.transaction do
      # A table this small would otherwise get a sequential scan.
      User.connection.execute("SET LOCAL enable_seqscan = off")
      # On so few rows, the order by handle can pick the plain handle index.
      User.connection.select_values("EXPLAIN #{relation.unscope(:order, :limit).to_sql}").join("\n")
    end
  end
end
