require "test_helper"

class Moderation::ItemsControllerTest < ActionDispatch::IntegrationTest
  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @comment = create :solution_comment, author: create(:user, roles: [])
    Moderation::FlagSolutionComment.(@comment, source: :jev, reason: "Spam")
    @item = ModerationItem.find_by(subject: @comment)
  end

  test "redirects regular users" do
    sign_in!(create(:user))

    post approve_moderation_item_path(@item)

    assert_redirected_to root_path
    assert @comment.reload.moderation_flagged?
  end

  test "approve approves the content" do
    sign_in!(@moderator)

    post approve_moderation_item_path(@item)

    assert_redirected_to moderation_users_path
    assert @comment.reload.moderation_approved?
    assert @item.reload.state_resolved?
  end

  test "reject rejects the content" do
    sign_in!(@moderator)

    post reject_moderation_item_path(@item)

    assert @comment.reload.moderation_rejected?
  end

  test "dismiss dismisses the item" do
    sign_in!(@moderator)

    post dismiss_moderation_item_path(@item)

    assert @item.reload.state_dismissed?
    assert @comment.reload.moderation_none?
  end

  test "an item that is already decided cannot be decided again" do
    sign_in!(@moderator)
    Moderation::DismissItem.(@item, @moderator)

    post reject_moderation_item_path(@item)

    assert_redirected_to moderation_users_path
    assert_equal "That item is already decided.", flash[:alert]
    assert @comment.reload.moderation_none?
  end

  test "a user item cannot be approved or rejected as content" do
    sign_in!(@moderator)
    user = create :user
    item = Moderation::CreateItem.(user, user, :jev, reason: "Odd")

    post approve_moderation_item_path(item)

    assert_equal "Approve or disable the user instead.", flash[:alert]
    assert item.reload.state_open?
  end
end
