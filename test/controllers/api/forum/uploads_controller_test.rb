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

  test "stores an SVG as a PNG" do
    setup_user
    file = fixture_file_upload("forum/diagram.svg", "image/svg+xml")

    post api_forum_uploads_path, params: { file: }, headers: @headers

    assert_response :created
    assert_equal "![diagram.png](#{response.parsed_body.dig('upload', 'url')})", response.parsed_body.dig("upload", "markdown")
  end

  test "says why an SVG was rejected" do
    setup_user
    file = fixture_file_upload("forum/malformed.svg", "image/svg+xml")

    post api_forum_uploads_path, params: { file: }, headers: @headers

    assert_response :bad_request
    assert_equal ["must be a valid SVG image"], response.parsed_body.dig("error", "errors", "file")
    assert_equal 0, Forum::Upload.count
  end

  test "rejects a missing file" do
    setup_user

    post api_forum_uploads_path, headers: @headers

    assert_response :bad_request
  end

  test "rejects a file that isn't an upload" do
    setup_user

    post api_forum_uploads_path, params: { file: "some-signed-blob-id" }, headers: @headers

    assert_response :unprocessable_entity
    assert_equal "forum_upload_invalid", response.parsed_body.dig("error", "type")
  end

  test "is limited to 20 uploads in 10 minutes" do
    setup_user
    Rails.cache.write("rate-limit:forum_uploads:#{@current_user.id}", 20)
    file = fixture_file_upload(Rails.root.join("app", "images", "favicon.png"), "image/png")

    post api_forum_uploads_path, params: { file: }, headers: @headers

    assert_response :too_many_requests
    assert_equal 0, Forum::Upload.count
  end
end
