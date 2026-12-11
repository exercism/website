require "test_helper"

class ForumTest < ActiveSupport::TestCase
  test "the system user is a moderator and in every audience" do
    user = create :user, :system

    assert Forum.moderator?(user)
    assert_equal Forum::Category::AUDIENCES, Forum.audiences(user)
    assert_equal Forum::Category.all.map(&:key), Forum::Category.visible_to(user).map(&:key)
  end

  test "other users are in the audiences their roles give them" do
    assert_equal %i[everyone], Forum.audiences(create(:user))
    assert_equal %i[everyone], Forum.audiences(nil)
    refute Forum.moderator?(nil)
    assert_equal %i[everyone bootcamp moderators], Forum.audiences(create(:user, roles: [:moderator]))
    assert_equal %i[everyone bootcamp moderators maintainer_admins], Forum.audiences(create(:user, roles: [:admin]))
  end
end
