require_relative "../../base_test_case"

class API::Forum::Posts::ReportsControllerTest < API::BaseTestCase
  include ActionCable::TestHelper

  guard_incorrect_token! :api_forum_post_report_path, args: 1, method: :post

  setup do
    create :user, :system
  end

  test "reports a post to the moderators" do
    setup_user(create(:user, roles: [:staff]))
    post_record = create :forum_post, user: create(:user, roles: [:staff])

    post api_forum_post_report_path(post_record), params: { reason: "Rude" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal post_record.id, response.parsed_body.dig("post", "id")
    refute response.parsed_body.dig("post", "is_being_checked")
    item = ModerationItem.last
    assert_equal [post_record, @current_user, "Rude"], [item.record, item.reporter, item.reason]
  end

  test "tells moderators who have the thread open" do
    setup_user(create(:user, roles: [:staff]))
    post_record = create :forum_post, user: create(:user, roles: [:staff])

    assert_broadcasts "inertia:#{post_record.thread.to_gid_param}", 1 do
      post api_forum_post_report_path(post_record), params: { reason: "Rude" }, headers: @headers, as: :json
    end
  end

  test "a reported post by a maturing author comes back pending moderation" do
    setup_user(create(:user, roles: [:staff]))
    post_record = create :forum_post, user: maturing_user

    post api_forum_post_report_path(post_record), params: { reason: "Rude" }, headers: @headers, as: :json

    assert_response :ok
    assert response.parsed_body.dig("post", "is_being_checked")
    assert post_record.reload.moderation_flagged?
  end

  test "the reason is optional" do
    setup_user(create(:user, roles: [:staff]))
    post_record = create :forum_post, user: create(:user, roles: [:staff])

    post api_forum_post_report_path(post_record), headers: @headers, as: :json

    assert_response :ok
    assert_nil ModerationItem.last.reason
  end

  test "an untrusted user can't report" do
    setup_user(create(:user, roles: []))
    post_record = create :forum_post

    post api_forum_post_report_path(post_record), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_post_not_reportable", response.parsed_body.dig("error", "type")
    assert_equal "You can't report posts yet.", response.parsed_body.dig("error", "message")
    assert_equal 0, ModerationItem.count
  end

  test "you can't report your own post" do
    setup_user(create(:user, roles: [:staff]))
    post_record = create :forum_post, user: @current_user

    post api_forum_post_report_path(post_record), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "You can't report your own post.", response.parsed_body.dig("error", "message")
  end

  test "stops at the daily limit" do
    setup_user(create(:user, roles: [:staff]))
    author = create :user, roles: [:staff]
    Moderation::ReportContent::DAILY_LIMIT.times do
      Moderation::ReportContent.(create(:forum_post, user: author), @current_user, nil)
    end

    post api_forum_post_report_path(create(:forum_post, user: author)), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_report_limit_reached", response.parsed_body.dig("error", "type")
  end

  test "a deleted opening post is a 404" do
    setup_user(create(:user, roles: [:staff]))
    post_record = create :forum_post, number: 1, deleted_at: Time.current

    post api_forum_post_report_path(post_record), headers: @headers, as: :json

    assert_response :not_found
    assert_equal 0, ModerationItem.count
  end
end
