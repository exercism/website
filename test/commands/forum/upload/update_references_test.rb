require "test_helper"

class Forum::Upload::UpdateReferencesTest < ActiveSupport::TestCase
  test "a new post records the uploads it shows" do
    upload = create :forum_upload
    other = create :forum_upload

    post = Forum::Post::Create.(create(:forum_thread), create(:user), "![](#{upload.url})")

    assert_equal [upload.id], post.upload_references.pluck(:upload_id)
    assert_empty other.references
  end

  test "a new thread records the uploads its opening post shows" do
    upload = create :forum_upload
    user = create :user

    thread = Forum::Thread::Create.(user, Forum::Category.find(:off_topic), "A title", "![](#{upload.url})")

    assert_equal [thread.posts.first.id], upload.references.pluck(:post_id)
  end

  test "an edit adds new uploads and keeps the ones it takes out, which the revision still shows" do
    first = create :forum_upload
    second = create :forum_upload
    post = Forum::Post::Create.(create(:forum_thread), create(:user), "![](#{first.url})")

    Forum::Post::Update.(post, post.user, "![](#{second.url})")

    assert_equal [first.id, second.id].sort, post.upload_references.pluck(:upload_id).sort
  end

  test "a draft records its uploads, and a save that takes one out releases it" do
    kept = create :forum_upload, unreferenced_at: 3.days.ago
    removed = create :forum_upload, unreferenced_at: 3.days.ago
    user = create :user
    draft = Forum::Draft::Save.(user, "new-thread", { content_markdown: "![](#{kept.url}) ![](#{removed.url})" })
    assert_equal [kept.id, removed.id].sort, draft.upload_references.pluck(:upload_id).sort

    kept_at = kept.reload.unreferenced_at

    freeze_time do
      Forum::Draft::Save.(user, "new-thread", { content_markdown: "![](#{kept.url})" })

      assert_equal [kept.id], draft.upload_references.pluck(:upload_id)
      assert_equal Time.current, removed.reload.unreferenced_at
      assert_equal kept_at, kept.reload.unreferenced_at
    end
  end

  test "publishing a reply hands the draft's uploads to the post" do
    upload = create :forum_upload
    thread = create :forum_thread
    user = create :user
    Forum::Draft::Save.(user, Forum::Draft.reply_key(thread), { content_markdown: "![](#{upload.url})" })

    post = Forum::Post::Create.(thread, user, "![](#{upload.url})")

    assert_equal [post.id], upload.references.pluck(:post_id)
    assert_equal 0, Forum::Draft.count
  end

  test "discarding a draft releases its uploads" do
    upload = create :forum_upload, unreferenced_at: 3.days.ago
    draft = create :forum_draft, content_markdown: "![](#{upload.url})"

    freeze_time do
      draft.destroy

      assert_empty upload.references
      assert_equal Time.current, upload.reload.unreferenced_at
    end
  end

  test "saving the same text twice records each upload once" do
    upload = create :forum_upload
    draft = create :forum_draft, content_markdown: "![](#{upload.url})"

    Forum::Upload::UpdateReferences.(draft, "![](#{upload.url}) ![](#{upload.url})")
    Forum::Upload::UpdateReferences.(draft, "![](#{upload.url})")

    assert_equal 1, draft.upload_references.count
  end

  test "deleting an upload deletes its references" do
    upload = create :forum_upload
    post = create :forum_post, content_markdown: "![](#{upload.url})"

    upload.destroy

    assert_empty post.upload_references
  end
end
