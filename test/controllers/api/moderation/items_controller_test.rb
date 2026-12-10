require_relative '../base_test_case'

class API::Moderation::ItemsControllerTest < API::BaseTestCase
  guard_incorrect_token! :approve_api_moderation_item_path, args: 1, method: :post
  guard_incorrect_token! :reject_api_moderation_item_path, args: 1, method: :post
  guard_incorrect_token! :dismiss_api_moderation_item_path, args: 1, method: :post

  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @comment = create :solution_comment, author: maturing_user
    Moderation::Flag.(@comment.content_markdown, @comment.author, jev_flagged, record: @comment)
    @item = ModerationItem.find_by(subject: @comment)
  end

  test "refuses regular users, staff and maintainer admins" do
    [create(:user), create(:user, :staff), create(:user, :maintainer_admin)].each do |user|
      setup_user(user)

      post approve_api_moderation_item_path(@item), headers: @headers, as: :json

      assert_response :forbidden
      assert @comment.reload.moderation_flagged?
    end
  end

  test "approve approves the post for moderators and admins" do
    setup_user(create(:user, :admin))

    post approve_api_moderation_item_path(@item), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ message: "Approved that post." })
    assert @comment.reload.moderation_approved?
    assert @item.reload.state_dismissed?
  end

  test "approve clears a report on a trusted author's forum post, which stays visible" do
    setup_user(@moderator)
    forum_post = create :forum_post, user: create(:user, roles: [:staff])
    Moderation::ReportContent.(forum_post, create(:user, roles: [:staff]), "Rude")
    item = forum_post.reload.moderation_items.sole

    post approve_api_moderation_item_path(item), headers: @headers, as: :json

    assert_response :ok
    assert item.reload.state_dismissed?
    assert forum_post.reload.moderation_approved?
    assert forum_post.shown_to_others?
    assert_nil Forum::SerializePost.(forum_post, @moderator)[:moderation]
  end

  test "refuses moderators an item about a post in an area they can't see" do
    setup_user(@moderator)
    thread = create :forum_thread, category: Forum::Category.find(:building_maintainer_admins)
    forum_post = create :forum_post, thread:, user: create(:user, roles: [:maintainer_admin])
    Moderation::ReportContent.(forum_post, create(:user, roles: [:maintainer_admin]), "Rude")
    item = forum_post.reload.moderation_items.sole

    post reject_api_moderation_item_path(item), headers: @headers, as: :json

    assert_response :conflict
    assert Forum::Post.exists?(forum_post.id)
    assert item.reload.state_open?
  end

  test "reject rejects the post" do
    setup_user(@moderator)

    post reject_api_moderation_item_path(@item), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ message: "Rejected that post." })
    assert @comment.reload.moderation_rejected?
    assert_equal @moderator, @item.reload.resolved_by
  end

  test "dismiss dismisses an item about a user" do
    setup_user(@moderator)
    user = create :user
    item = Moderation::CreateReviewItem.(user, user, jev_flagged)

    post dismiss_api_moderation_item_path(item), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ message: "Dismissed that item." })
    assert item.reload.state_dismissed?
    assert user.reload.moderation_none?
  end

  test "tells the moderator when someone has already dealt with the item" do
    setup_user(@moderator)
    Moderation::UpdateContentStatus.(@comment, :approved, actor: create(:user, roles: [:moderator]))

    post reject_api_moderation_item_path(@item), headers: @headers, as: :json

    assert_response :conflict
    assert_json_response({ error: { type: "moderation_already_handled", message: "Someone has already dealt with this." } })
    assert @comment.reload.moderation_approved?
  end

  test "tells the moderator when the item no longer exists" do
    setup_user(@moderator)
    @item.destroy!

    post approve_api_moderation_item_path(@item), headers: @headers, as: :json

    assert_response :conflict
    assert_json_response({ error: { type: "moderation_already_handled", message: "Someone has already dealt with this." } })
  end

  test "an item about a post cannot be dismissed" do
    setup_user(@moderator)

    post dismiss_api_moderation_item_path(@item), headers: @headers, as: :json

    assert_response :bad_request
    assert_json_response({ error: { type: "moderation_item_about_post", message: "Approve or reject the post instead." } })
    assert @item.reload.state_open?
    assert @comment.reload.moderation_flagged?
  end

  test "an item about a user cannot be approved or rejected as a post" do
    setup_user(@moderator)
    user = create :user
    item = Moderation::CreateReviewItem.(user, user, jev_flagged)

    post approve_api_moderation_item_path(item), headers: @headers, as: :json

    assert_response :bad_request
    assert_json_response({ error: { type: "moderation_item_about_user", message: "Approve or disable the user instead." } })
    assert item.reload.state_open?
  end
end
