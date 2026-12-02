require "test_helper"

class Forum::Upload::CreateTest < ActiveSupport::TestCase
  test "stores an image as it is" do
    png = Rails.root.join("app", "images", "favicon.png").binread
    upload = Forum::Upload::Create.(create(:user), file(png, "image/png", "screenshot.png"))

    assert_equal "image/png", upload.file.content_type
    assert_equal "screenshot.png", upload.file.filename.to_s
  end

  test "stores an SVG as a PNG" do
    upload = Forum::Upload::Create.(create(:user), file(diagram, "image/svg+xml", "diagram.svg"))

    assert_equal "image/png", upload.file.content_type
    assert_equal "diagram.png", upload.file.filename.to_s
    assert upload.file.download.start_with?("\x89PNG".b)
  end

  test "treats markup as an SVG whatever type and name it is sent with" do
    upload = Forum::Upload::Create.(create(:user), file(diagram, "image/png", "photo.png"))

    assert_equal "image/png", upload.file.content_type
    assert upload.file.download.start_with?("\x89PNG".b)
  end

  test "rejects markup that isn't an SVG" do
    error = assert_raises ActiveRecord::RecordInvalid do
      Forum::Upload::Create.(create(:user), file("<html><script>alert(1)</script></html>", "image/png", "photo.png"))
    end

    assert_equal ["must be a valid SVG image"], error.record.errors[:file]
    assert_equal 0, Forum::Upload.count
  end

  test "rejects an SVG that can't be converted in time" do
    Forum::Upload::ConvertSVG.stubs(:call).raises(SVGTooComplexError)

    error = assert_raises ActiveRecord::RecordInvalid do
      Forum::Upload::Create.(create(:user), file(diagram, "image/svg+xml", "diagram.svg"))
    end

    assert_equal ["is an SVG image too complex for us to convert"], error.record.errors[:file]
    assert_equal 0, Forum::Upload.count
  end

  private
  def diagram = file_fixture("forum/diagram.svg").read
  def file(content, type, name) = Rack::Test::UploadedFile.new(StringIO.new(content), type, original_filename: name)
end
