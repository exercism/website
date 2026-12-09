require "test_helper"

class UploadedImage::ResetUserTest < ActiveSupport::TestCase
  test "moves images that something shows to the ghost user and destroys the rest" do
    ghost = create :user, :ghost
    user = create :user
    shown = create :uploaded_image, user: user
    unused = create :uploaded_image, user: user
    others = create :uploaded_image
    create :forum_post, content_markdown: "![](#{shown.url})"

    UploadedImage::ResetUser.(user)

    assert_equal ghost.id, shown.reload.user_id
    refute UploadedImage.exists?(unused.id)
    assert UploadedImage.exists?(others.id)
  end
end
