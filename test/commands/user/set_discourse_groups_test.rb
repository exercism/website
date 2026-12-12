require "test_helper"

class User::SetDiscourseGroupsTest < ActiveSupport::TestCase
  test "runs a job queued before the forum moved without calling Discourse" do
    user = create :user, insiders_status: :active

    assert_nil User::SetDiscourseGroups.(user)
  end
end
