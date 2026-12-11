require "test_helper"

class UploadedImageTest < ActiveSupport::TestCase
  test "accepts images and returns a URL" do
    upload = UploadedImage.create!(user: create(:user), file: image_file)

    assert_match %r{/rails/active_storage/blobs/proxy/.+/screenshot\.png\z}, upload.url
  end

  test "shortens a filename that is too long to store" do
    name = "pako-#{'eNqNVltvmzAU' * 75}.png"
    tempfile = Tempfile.new(["upload", ".png"], binmode: true)
    IO.copy_stream(Rails.root.join("app", "images", "favicon.png"), tempfile)
    tempfile.rewind
    file = ActionDispatch::Http::UploadedFile.new(tempfile:, filename: name, type: "image/png")

    upload = UploadedImage.create!(user: create(:user), file:).reload

    assert_equal 255, upload.file.filename.to_s.length
    assert_equal "#{name.first(251)}.png", upload.file.filename.to_s
  ensure
    tempfile&.close!
  end

  test "shortens a long filename given with the file's contents" do
    io = File.open(Rails.root.join("app", "images", "favicon.png"), "rb")
    upload = UploadedImage.create!(user: create(:user), file: { io:, filename: "#{'a' * 300}.jpeg", content_type: "image/png" }).reload

    assert_equal "#{'a' * 250}.jpeg", upload.file.filename.to_s
  ensure
    io&.close
  end

  test "rejects other files" do
    file = Rack::Test::UploadedFile.new(StringIO.new("hello"), "text/plain", original_filename: "notes.txt")
    upload = UploadedImage.new(user: create(:user), file:)

    refute upload.valid?
    assert_includes upload.errors[:file], "must be a PNG, JPEG, GIF, WebP or SVG image"
  end

  test "in_text finds the uploads whose addresses appear in the text" do
    upload = create :uploaded_image
    linked = create :uploaded_image
    create :uploaded_image
    text = "![](#{upload.url}) and [a link](#{linked.url})\n\n```\n#{upload.url}\n```"

    assert_equal [upload, linked].sort, UploadedImage.in_text(text).sort
  end

  test "in_text ignores forged addresses and other attachments" do
    upload = create :uploaded_image
    user = create :user
    user.avatar.attach(io: File.open(Rails.root.join("app", "images", "favicon.png")), filename: "avatar.png")
    forged = upload.url.sub(%r{proxy/[^/]+/}, "proxy/abc--def/")

    assert_empty UploadedImage.in_text("![](#{forged}) ![](#{Exercism::Routes.rails_storage_proxy_url(user.avatar)})")
    assert_empty UploadedImage.in_text(nil)
  end

  test "abandoned is the uploads that nothing has shown for a day" do
    thread = create :forum_thread
    fresh = create :uploaded_image
    old = create :uploaded_image, unreferenced_at: 25.hours.ago
    in_post = create :uploaded_image, unreferenced_at: 25.hours.ago
    in_draft = create :uploaded_image, unreferenced_at: 25.hours.ago
    create :forum_post, thread:, content_markdown: "![](#{in_post.url})"
    create :forum_draft, content_markdown: "![](#{in_draft.url})"

    assert_equal [old], UploadedImage.abandoned.to_a
    refute_includes UploadedImage.abandoned, fresh
  end

  private
  def image_file
    Rack::Test::UploadedFile.new(Rails.root.join("app", "images", "favicon.png"), "image/png", original_filename: "screenshot.png")
  end
end
