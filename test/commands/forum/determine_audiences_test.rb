require "test_helper"

class Forum::DetermineAudiencesTest < ActiveSupport::TestCase
  test "the system user is in every audience" do
    user = create :user, :system

    assert_equal Forum::Category::AUDIENCES, Forum::DetermineAudiences.(user)
    assert_equal Forum::Category.all.map(&:key), Forum::Category.visible_to(user).map(&:key)
  end

  test "other users are in the audiences their roles give them" do
    assert_equal %i[everyone], Forum::DetermineAudiences.(create(:user))
    assert_equal %i[everyone], Forum::DetermineAudiences.(nil)
    assert_equal %i[everyone bootcamp moderators], Forum::DetermineAudiences.(create(:user, roles: [:moderator]))
    assert_equal %i[everyone bootcamp moderators maintainer_admins], Forum::DetermineAudiences.(create(:user, roles: [:admin]))
  end

  test "bootcamp attendees and mentors are in the bootcamp audience" do
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)

    assert_equal %i[everyone bootcamp], Forum::DetermineAudiences.(attendee)
  end
end
