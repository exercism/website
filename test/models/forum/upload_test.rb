require "test_helper"

class Forum::UploadTest < ActiveSupport::TestCase
  test "accepts images and returns a URL" do
    upload = Forum::Upload.create!(user: create(:user), file: image_file)

    assert_match %r{/rails/active_storage/blobs/proxy/.+/screenshot\.png\z}, upload.url
  end

  test "rejects other files" do
    file = Rack::Test::UploadedFile.new(StringIO.new("hello"), "text/plain", original_filename: "notes.txt")
    upload = Forum::Upload.new(user: create(:user), file:)

    refute upload.valid?
    assert_includes upload.errors[:file], "must be a PNG, JPEG, GIF, WebP or SVG image"
  end

  private
  def image_file
    Rack::Test::UploadedFile.new(Rails.root.join("app", "images", "favicon.png"), "image/png", original_filename: "screenshot.png")
  end
end
