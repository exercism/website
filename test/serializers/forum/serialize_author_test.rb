require "test_helper"

class Forum::SerializeAuthorTest < ActiveSupport::TestCase
  test "returns nil without a user" do
    assert_nil Forum::SerializeAuthor.(nil)
  end

  test "links the profile of a user with a public profile" do
    user = create :user, handle: "bob", flair: :insider, reputation: 12_400
    create(:user_profile, user:)

    expected = {
      handle: "bob",
      avatar_url: user.avatar_url,
      flair: :insider,
      reputation: "12.4k",
      profile_url: Exercism::Routes.profile_url(user)
    }
    assert_equal expected, Forum::SerializeAuthor.(user.reload)
  end

  test "has no profile_url for a user without a public profile" do
    user = create :user, handle: "bob"

    result = Forum::SerializeAuthor.(user)

    assert_nil result[:profile_url]
    assert_equal "0", result[:reputation]
  end
end
