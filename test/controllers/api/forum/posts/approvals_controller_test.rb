require_relative "../../base_test_case"

class API::Forum::Posts::ApprovalsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_post_approval_path, args: 1, method: :post

  setup do
    create :user, :system
  end

  test "a moderator approves a reply waiting for Jev, so everyone sees it" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:, moderation_status: :unchecked_presume_unsafe)
    assert_equal 1, thread.reload.posts_count

    post api_forum_post_approval_path(reply), headers: @headers, as: :json

    assert_response :ok
    assert reply.reload.moderation_approved?
    assert_includes Forum::Post.listed_for(nil), reply
    assert_equal 2, thread.reload.posts_count
    assert_nil response.parsed_body.dig("post", "moderation")
    assert_equal [@current_user, "content_approved"], ModerationAction.last.values_at(:actor, :action)
  end

  test "approving an opening post waiting for Jev shows its thread" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user, moderation_status: :unchecked_presume_unsafe)
    refute thread.reload.visible?

    post api_forum_post_approval_path(first), headers: @headers, as: :json

    assert_response :ok
    assert thread.reload.visible?
  end

  test "approving releases the notifications that waited for the check" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    watcher = create(:forum_thread_watch, thread:).user
    reply = create(:forum_post, thread:, moderation_status: :unchecked_presume_unsafe)
    Forum::Post::Notify.(reply)
    assert User::Notification.find_by!(user: watcher).held_for_moderation?

    post api_forum_post_approval_path(reply), headers: @headers, as: :json

    assert_response :ok
    refute User::Notification.find_by!(user: watcher).held_for_moderation?
  end

  test "Jev's later check leaves an approved post alone" do
    setup_user create(:user, roles: [:moderator])
    reply = create(:forum_post, moderation_status: :unchecked_presume_unsafe)

    post api_forum_post_approval_path(reply), headers: @headers, as: :json

    assert_equal :approved, Moderation::CheckContent.(record: reply.reload)
    assert reply.reload.moderation_approved?
  end

  test "a post Jev has already checked is already dealt with" do
    setup_user create(:user, roles: [:moderator])
    reply = create(:forum_post, moderation_status: :checked)

    post api_forum_post_approval_path(reply), headers: @headers, as: :json

    assert_response :conflict
    assert_equal "moderation_already_handled", response.parsed_body.dig("error", "type")
    assert reply.reload.moderation_checked?
  end

  test "only moderators can approve" do
    setup_user create(:user, roles: [:staff])
    reply = create(:forum_post, moderation_status: :unchecked_presume_unsafe)

    post api_forum_post_approval_path(reply), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_moderator_required", response.parsed_body.dig("error", "type")
    assert reply.reload.moderation_unchecked_presume_unsafe?
  end
end
