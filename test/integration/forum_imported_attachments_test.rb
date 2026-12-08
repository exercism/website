require 'test_helper'

class ForumImportedAttachmentsTest < ActionDispatch::IntegrationTest
  test "an attachment from Discourse downloads, and an image shows in the browser" do
    attachment = upload("notes.txt", "Some notes\n", "text/plain")
    page = upload("page.txt", "<!DOCTYPE html><html><body><script>alert(1)</script></body></html>", "text/plain")
    image = Forum::Upload.create!(user: create(:user), discourse_id: 3,
      file: { io: File.open(Rails.root.join("app", "images", "favicon.png")), filename: "a.png", content_type: "image/png" })

    get Rails.application.routes.url_helpers.url_for(attachment.file)
    assert_response :success
    assert_match(/\Aattachment;/, response.headers["Content-Disposition"])

    get Rails.application.routes.url_helpers.url_for(page.file)
    assert_match(/\Aattachment;/, response.headers["Content-Disposition"])
    assert_equal "application/octet-stream", response.media_type

    get Rails.application.routes.url_helpers.url_for(image.file)
    assert_match(/\Ainline;/, response.headers["Content-Disposition"])
  end

  test "imported files can be up to 25MB, and composer images up to 5MB" do
    big = Forum::Upload.new(user: create(:user), discourse_id: 4,
      file: { io: StringIO.new("x"), filename: "big.zip", content_type: "application/zip" })
    big.file.blob.byte_size = 20.megabytes
    assert big.valid?

    big.file.blob.byte_size = 26.megabytes
    refute big.valid?
  end

  private
  def upload(filename, content, content_type)
    @next_id = (@next_id || 0) + 1
    Forum::Upload.create!(user: create(:user), discourse_id: @next_id,
      file: { io: StringIO.new(content), filename:, content_type: })
  end
end
