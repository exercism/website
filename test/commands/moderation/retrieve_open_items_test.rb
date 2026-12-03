require "test_helper"

class Moderation::RetrieveOpenItemsTest < ActiveSupport::TestCase
  test "returns the open items about users or about content, oldest first" do
    user = create :user, roles: []
    comment = create :solution_comment, author: user
    first_user_item = Moderation::CreateReviewItem.(user, user, jev_flagged, text: "One")
    content_item = Moderation::CreateReviewItem.(comment, user, jev_flagged)
    second_user_item = Moderation::CreateReviewItem.(user, user, jev_flagged, text: "Two")
    Moderation::CreateReviewItem.(user, user, jev_flagged, text: "Closed").close!(state: :dismissed, actor: create(:user))

    assert_equal [first_user_item, second_user_item], Moderation::RetrieveOpenItems.(:users)
    assert_equal [content_item], Moderation::RetrieveOpenItems.(:content)
    assert_equal [first_user_item], Moderation::RetrieveOpenItems.(:users, limit: 1)
  end
end
