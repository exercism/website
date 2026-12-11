require "test_helper"

class UploadedImage::DeleteAbandonedTest < ActiveSupport::TestCase
  test "deletes an upload that nothing has shown for a day, with its file" do
    upload = create :uploaded_image, unreferenced_at: 25.hours.ago
    blob = upload.file.blob

    perform_enqueued_jobs { UploadedImage::DeleteAbandoned.() }

    refute UploadedImage.exists?(upload.id)
    refute ActiveStorage::Blob.exists?(blob.id)
    refute blob.service.exist?(blob.key)
  end

  test "keeps an upload made in the last day" do
    upload = create :uploaded_image

    UploadedImage::DeleteAbandoned.()

    assert UploadedImage.exists?(upload.id)
  end

  test "keeps an upload that a post or a draft shows" do
    in_post = create :uploaded_image, unreferenced_at: 3.days.ago
    in_draft = create :uploaded_image, unreferenced_at: 3.days.ago
    create :forum_post, content_markdown: "![](#{in_post.url})"
    create :forum_draft, content_markdown: "![](#{in_draft.url})"

    UploadedImage::DeleteAbandoned.()

    assert UploadedImage.exists?(in_post.id)
    assert UploadedImage.exists?(in_draft.id)
  end

  test "keeps an upload taken out of a draft in the last day" do
    upload = create :uploaded_image, unreferenced_at: 3.days.ago
    draft = create :forum_draft, content_markdown: "![](#{upload.url})"
    draft.update!(content_markdown: "Changed my mind")

    UploadedImage::DeleteAbandoned.()
    assert UploadedImage.exists?(upload.id)

    travel 25.hours do
      UploadedImage::DeleteAbandoned.()
    end
    refute UploadedImage.exists?(upload.id)
  end

  test "releases images whose referencer was deleted without its callbacks" do
    upload = create :uploaded_image, unreferenced_at: 3.days.ago
    post = create :forum_post, content_markdown: "![](#{upload.url})"
    Forum::Post.where(id: post.id).delete_all

    freeze_time do
      UploadedImage::DeleteAbandoned.()

      assert_empty upload.references
      assert_equal Time.current, upload.reload.unreferenced_at
    end

    travel 25.hours do
      UploadedImage::DeleteAbandoned.()
    end
    refute UploadedImage.exists?(upload.id)
  end

  test "the nightly job runs it" do
    UploadedImage::DeleteAbandoned.expects(:call)

    DeleteAbandonedUploadedImagesJob.perform_now
  end
end
