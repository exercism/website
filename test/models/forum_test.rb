require "test_helper"

class ForumTest < ActiveSupport::TestCase
  test "the system user is a moderator" do
    assert Forum.moderator?(create(:user, :system))
  end

  test "nobody signed out is a moderator" do
    refute Forum.moderator?(nil)
  end
end
