require "test_helper"

class Forum::SerializeAuthorTest < ActiveSupport::TestCase
  test "returns nil without a user" do
    assert_nil Forum::SerializeAuthor.(nil)
  end

  test "links the profile of a user with a public profile" do
    user = create :user, handle: "bob", flairs: %w[staff insider], reputation: 12_400
    create(:user_profile, user:)

    expected = {
      handle: "bob",
      avatar_url: user.avatar_url,
      flairs: %i[staff insider],
      reputation: 12_400,
      profile_url: Exercism::Routes.profile_url(user)
    }
    assert_equal expected, Forum::SerializeAuthor.(user.reload)
  end

  test "has no profile_url for a user without a public profile" do
    user = create :user, handle: "bob"

    result = Forum::SerializeAuthor.(user)

    assert_nil result[:profile_url]
    assert_equal 0, result[:reputation]
    assert_empty result[:flairs]
  end

  %i[system ghost].each do |trait|
    test "has no reputation or flairs for the #{trait} user" do
      user = create :user, trait, flairs: %w[moderator], reputation: 10

      result = Forum::SerializeAuthor.(user)

      assert_nil result[:reputation]
      assert_empty result[:flairs]
    end
  end

  test "serializes many authors without a query each" do
    users = Array.new(3) { |i| create :user, flairs: %w[insider], reputation: i * 1000 }
    users = User.where(id: users.map(&:id)).includes(:profile).to_a

    assert_no_queries { users.each { |user| Forum::SerializeAuthor.(user) } }
  end
end
