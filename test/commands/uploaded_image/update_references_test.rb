require "test_helper"

class UploadedImage::UpdateReferencesTest < ActiveSupport::TestCase
  test "a new post records the images it shows" do
    upload = create :uploaded_image
    other = create :uploaded_image

    post = Forum::Post::Create.(create(:forum_thread), create(:user), "![](#{upload.url})")

    assert_equal [upload.id], post.uploaded_image_references.pluck(:uploaded_image_id)
    assert_empty other.references
  end

  test "a new thread records the images its opening post shows" do
    upload = create :uploaded_image
    user = create :user

    thread = Forum::Thread::Create.(user, Forum::Category.find(:off_topic), "A title", "![](#{upload.url})")

    assert_equal [thread.posts.first.id], upload.references.where(referencer_type: "Forum::Post").pluck(:referencer_id)
  end

  test "an edit adds new images and keeps the ones it takes out, which the revision still shows" do
    first = create :uploaded_image
    second = create :uploaded_image
    post = Forum::Post::Create.(create(:forum_thread), create(:user), "![](#{first.url})")

    Forum::Post::Update.(post, post.user, "![](#{second.url})")

    assert_equal [first.id, second.id].sort, post.uploaded_image_references.pluck(:uploaded_image_id).sort
  end

  test "a draft records its images, and a save that takes one out releases it" do
    kept = create :uploaded_image, unreferenced_at: 3.days.ago
    removed = create :uploaded_image, unreferenced_at: 3.days.ago
    user = create :user
    draft = Forum::Draft::Save.(user, "new-thread", { content_markdown: "![](#{kept.url}) ![](#{removed.url})" })
    assert_equal [kept.id, removed.id].sort, draft.uploaded_image_references.pluck(:uploaded_image_id).sort

    kept_at = kept.reload.unreferenced_at

    freeze_time do
      Forum::Draft::Save.(user, "new-thread", { content_markdown: "![](#{kept.url})" })

      assert_equal [kept.id], draft.uploaded_image_references.pluck(:uploaded_image_id)
      assert_equal Time.current, removed.reload.unreferenced_at
      assert_equal kept_at, kept.reload.unreferenced_at
    end
  end

  test "publishing a reply hands the draft's images to the post" do
    upload = create :uploaded_image
    thread = create :forum_thread
    user = create :user
    Forum::Draft::Save.(user, Forum::Draft.reply_key(thread), { content_markdown: "![](#{upload.url})" })

    post = Forum::Post::Create.(thread, user, "![](#{upload.url})")

    assert_equal [post.id], upload.references.where(referencer_type: "Forum::Post").pluck(:referencer_id)
    assert_equal 0, Forum::Draft.count
  end

  test "discarding a draft releases its images" do
    upload = create :uploaded_image, unreferenced_at: 3.days.ago
    draft = create :forum_draft, content_markdown: "![](#{upload.url})"

    freeze_time do
      draft.destroy

      assert_empty upload.references
      assert_equal Time.current, upload.reload.unreferenced_at
    end
  end

  test "saving the same text twice records each image once" do
    upload = create :uploaded_image
    draft = create :forum_draft, content_markdown: "![](#{upload.url})"

    UploadedImage::UpdateReferences.(draft, "![](#{upload.url}) ![](#{upload.url})")
    UploadedImage::UpdateReferences.(draft, "![](#{upload.url})")

    assert_equal 1, draft.uploaded_image_references.count
  end

  test "deleting an image deletes its references" do
    upload = create :uploaded_image
    post = create :forum_post, content_markdown: "![](#{upload.url})"

    upload.destroy

    assert_empty post.uploaded_image_references
  end
end
