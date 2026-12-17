require_relative '../base_test_case'

class API::Moderation::UsersControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_moderation_users_path, method: :post
  guard_incorrect_token! :approve_api_moderation_user_path, args: 1, method: :post
  guard_incorrect_token! :disable_api_moderation_user_path, args: 1, method: :post
  guard_incorrect_token! :reverse_api_moderation_user_path, args: 1, method: :post

  setup do
    @moderator = create :user, roles: [:moderator]
    setup_user(@moderator)
  end

  test "refuses maintainer admins without changing anything" do
    setup_user(create(:user, :maintainer_admin))
    user = create :user, handle: "someone"

    post disable_api_moderation_user_path("someone"), headers: @headers, as: :json

    assert_response :forbidden
    refute user.reload.disabled?
  end

  test "create disables a user and records the reason" do
    user = create :user, handle: "someone"

    post api_moderation_users_path, params: { handle: " someone ", reason: "Spam" }, headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ message: "someone is now disabled." })
    assert user.reload.disabled?
    assert_equal [@moderator, "Spam"], [ModerationAction.last.actor, ModerationAction.last.reason]
  end

  test "disabling a user from a forum post rejects the post, which deletes it" do
    create :user, :system
    user = create :user, handle: "someone"
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    reply = create :forum_post, thread:, user:, moderation_status: :flagged
    other = create(:forum_post, thread:, user:)

    post disable_api_moderation_user_path("someone"), params: { content_type: "Forum::Post", content_id: reply.id },
      headers: @headers, as: :json

    assert_response :ok
    assert user.reload.disabled?
    refute Forum::Post.exists?(reply.id)
    assert other.reload.moderation_author_disabled?
  end

  test "disabling a user from other content rejects it, and it stays rejected if they are enabled again" do
    user = create :user, handle: "someone"
    comment = create :solution_comment, author: user, moderation_status: :flagged
    other = create :solution_comment, author: user, moderation_status: :checked

    post disable_api_moderation_user_path("someone"), params: { content_type: "Solution::Comment", content_id: comment.id },
      headers: @headers, as: :json
    post reverse_api_moderation_user_path("someone"), headers: @headers, as: :json

    assert comment.reload.moderation_rejected?
    assert other.reload.moderation_checked?
    assert_equal "content_rejected", ModerationAction.find_by(subject: comment).action
  end

  test "disabling a user rejects nothing that someone else wrote, or that the moderator can't open" do
    user = create :user, handle: "someone"
    others = create :solution_comment, moderation_status: :checked
    thread = create :forum_thread, category: Forum::Category.find(:building_maintainer_admins)
    hidden = create :forum_post, thread:, user:, moderation_status: :flagged

    post disable_api_moderation_user_path("someone"), params: { content_type: "Solution::Comment", content_id: others.id },
      headers: @headers, as: :json
    Moderation::UpdateUserStatus.(user, :none, @moderator)
    post disable_api_moderation_user_path("someone"), params: { content_type: "Forum::Post", content_id: hidden.id },
      headers: @headers, as: :json

    assert user.reload.disabled?
    assert others.reload.moderation_checked?
    assert hidden.reload.moderation_author_disabled?
    assert_equal "flagged", Forum::Post.moderation_statuses.key(hidden.moderation_status_before_author_disabled)
  end

  test "disabling iHiD from his content rejects nothing" do
    ihid = create :user, id: User::IHID_USER_ID, handle: "ihid"
    comment = create :solution_comment, author: ihid, moderation_status: :flagged

    post disable_api_moderation_user_path("ihid"), params: { content_type: "Solution::Comment", content_id: comment.id },
      headers: @headers, as: :json

    assert_response :bad_request
    assert comment.reload.moderation_flagged?
  end

  test "create refuses iHiD and the moderator themselves" do
    ihid = create :user, id: User::IHID_USER_ID, handle: "ihid"

    ["ihid", @moderator.handle].each do |handle|
      post api_moderation_users_path, params: { handle: }, headers: @headers, as: :json

      assert_response :bad_request
      assert_json_response(
        { error: { type: "moderation_user_cannot_be_restricted", message: "That user cannot be restricted." } }
      )
    end
    refute ihid.reload.disabled?
    refute @moderator.reload.disabled?
  end

  test "create handles an unknown handle" do
    post api_moderation_users_path, params: { handle: "nobody" }, headers: @headers, as: :json

    assert_response :not_found
    assert_json_response(
      { error: { type: "moderation_user_not_found", message: "Could not find a user with that handle." } }
    )
  end

  test "approve, disable and reverse change the status" do
    user = create :user, handle: "someone", moderation_status: :purgatory

    post approve_api_moderation_user_path("someone"), headers: @headers, as: :json
    assert_json_response({ message: "someone is approved." })
    assert user.reload.moderation_approved?
    post disable_api_moderation_user_path("someone"), headers: @headers, as: :json
    assert_json_response({ message: "someone is now disabled." })
    assert user.reload.disabled?
    post reverse_api_moderation_user_path("someone"), headers: @headers, as: :json
    assert_json_response({ message: "someone is back to normal." })
    assert user.reload.moderation_none?
    assert_equal %w[approved disabled none], ModerationAction.order(:id).pluck(:action)
  end

  test "approving a user approves their flagged posts" do
    create :user, :system
    user = create :user, handle: "flagged-one", roles: []
    comment = create :solution_comment, author: user
    Moderation::Flag.(comment.content_markdown, user, jev_flagged, record: comment)

    post approve_api_moderation_user_path("flagged-one"), headers: @headers, as: :json

    assert user.reload.moderation_approved?
    assert comment.reload.moderation_approved?
    assert_empty ModerationItem.open_items
  end

  test "disabling a user resolves their items" do
    create :user, :system
    user = create :user, handle: "flagged-one", roles: []
    Moderation::FlagUser.(user, jev_flagged)

    post disable_api_moderation_user_path("flagged-one"), headers: @headers, as: :json

    assert user.reload.disabled?
    assert_empty ModerationItem.open_items
  end

  test "tells the moderator when someone has already made the same decision" do
    create :user, handle: "approved-one", moderation_status: :approved
    create :user, handle: "disabled-one", moderation_status: :disabled
    create :user, handle: "enabled-one"

    [
      approve_api_moderation_user_path("approved-one"),
      disable_api_moderation_user_path("disabled-one"),
      reverse_api_moderation_user_path("enabled-one")
    ].each do |path|
      post path, headers: @headers, as: :json

      assert_response :conflict
      assert_json_response(
        { error: { type: "moderation_already_handled", message: "Someone has already dealt with this." } }
      )
    end
    assert_equal 0, ModerationAction.count
  end
end
