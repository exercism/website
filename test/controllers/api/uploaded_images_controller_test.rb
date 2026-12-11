require_relative "./base_test_case"

class API::UploadedImagesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_uploaded_images_path, method: :post

  test "uploads an image and returns markdown to embed it" do
    setup_user
    file = fixture_file_upload(Rails.root.join("app", "images", "favicon.png"), "image/png")

    post api_uploaded_images_path, params: { file: }, headers: @headers

    assert_response :created
    image = response.parsed_body["uploaded_image"]
    assert_match %r{/rails/active_storage/blobs/proxy/.+/favicon\.png\z}, image["url"]
    assert_equal "![favicon.png](#{image['url']})", image["markdown"]
    assert_equal @current_user, UploadedImage.last.user
  end

  test "stores an SVG as a PNG" do
    setup_user
    file = fixture_file_upload("uploaded_images/diagram.svg", "image/svg+xml")

    post api_uploaded_images_path, params: { file: }, headers: @headers

    assert_response :created
    assert_equal "![diagram.png](#{response.parsed_body.dig('uploaded_image', 'url')})",
      response.parsed_body.dig("uploaded_image", "markdown")
  end

  test "says why an SVG was rejected" do
    setup_user
    file = fixture_file_upload("uploaded_images/malformed.svg", "image/svg+xml")

    post api_uploaded_images_path, params: { file: }, headers: @headers

    assert_response :bad_request
    assert_equal ["must be a valid SVG image"], response.parsed_body.dig("error", "errors", "file")
    assert_equal 0, UploadedImage.count
  end

  test "rejects a missing file" do
    setup_user

    post api_uploaded_images_path, headers: @headers

    assert_response :bad_request
  end

  test "rejects a file that isn't an upload" do
    setup_user

    post api_uploaded_images_path, params: { file: "some-signed-blob-id" }, headers: @headers

    assert_response :unprocessable_entity
    assert_equal "uploaded_image_invalid", response.parsed_body.dig("error", "type")
  end

  test "is limited to 20 images in 10 minutes" do
    setup_user
    Rails.cache.write("rate-limit:uploaded_images:#{@current_user.id}", 20)
    file = fixture_file_upload(Rails.root.join("app", "images", "favicon.png"), "image/png")

    post api_uploaded_images_path, params: { file: }, headers: @headers

    assert_response :too_many_requests
    assert_equal 0, UploadedImage.count
  end
end
