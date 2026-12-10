require "test_helper"

class Moderation::RetrieveOpenItemsTest < ActiveSupport::TestCase
  test "returns the open items about users or about content, oldest first" do
    user = create :user, roles: []
    comment = create :solution_comment, author: user
    first_user_item = Moderation::CreateReviewItem.(user, user, jev_flagged, text: "One")
    content_item = Moderation::CreateReviewItem.(comment, user, jev_flagged)
    second_user_item = Moderation::CreateReviewItem.(user, user, jev_flagged, text: "Two")
    Moderation::CreateReviewItem.(user, user, jev_flagged, text: "Closed").close!(state: :dismissed, actor: create(:user))

    moderator = create :user, roles: [:moderator]
    assert_equal [first_user_item, second_user_item], Moderation::RetrieveOpenItems.(:users, moderator:)
    assert_equal [content_item], Moderation::RetrieveOpenItems.(:content, moderator:)
    assert_equal [first_user_item], Moderation::RetrieveOpenItems.(:users, moderator:, limit: 1)
  end

  test "leaves out items about forum posts in an area the moderator can't see" do
    author = create :user, roles: []
    admins_post = create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_maintainer_admins)),
      user: author
    public_post = create :forum_post, user: author
    report = Moderation::Report.new(reporter: create(:user), reason: "Rude")
    admins_item = Moderation::CreateReviewItem.(admins_post, author, report, record: admins_post)
    public_item = Moderation::CreateReviewItem.(public_post, author, report, record: public_post)
    admins_user_item = Moderation::CreateReviewItem.(author, author, report, text: "Rude", record: admins_post)
    user_item = Moderation::CreateReviewItem.(author, author, report, text: "Rude")

    moderator = create :user, roles: [:moderator]
    assert_equal [public_item], Moderation::RetrieveOpenItems.(:content, moderator:)
    assert_equal [user_item], Moderation::RetrieveOpenItems.(:users, moderator:)
    assert_equal 1, Moderation::CountPostsToCheck.(moderator)

    maintainer_admin = create :user, roles: %i[moderator maintainer_admin]
    assert_equal [admins_item, public_item], Moderation::RetrieveOpenItems.(:content, moderator: maintainer_admin)
    assert_equal [admins_user_item, user_item], Moderation::RetrieveOpenItems.(:users, moderator: maintainer_admin)
    assert_equal 2, Moderation::CountPostsToCheck.(maintainer_admin)
  end
end
