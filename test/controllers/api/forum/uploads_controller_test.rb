require_relative "../base_test_case"

class API::Forum::UploadsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_uploads_path, method: :post

  test "uploads an image and returns markdown to embed it" do
    setup_user
    file = fixture_file_upload(Rails.root.join("app", "images", "favicon.png"), "image/png")

    post api_forum_uploads_path, params: { file: }, headers: @headers

    assert_response :created
    upload = response.parsed_body["upload"]
    assert_match %r{/rails/active_storage/blobs/proxy/.+/favicon\.png\z}, upload["url"]
    assert_equal "![favicon.png](#{upload['url']})", upload["markdown"]
    assert_equal @current_user, Forum::Upload.last.user
  end

  test "rejects a missing file" do
    setup_user

    post api_forum_uploads_path, headers: @headers

    assert_response :bad_request
  end
end
