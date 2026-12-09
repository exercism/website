require "test_helper"

class Forum::Upload::DeleteAbandonedTest < ActiveSupport::TestCase
  test "deletes an upload that nothing has shown for a day, with its file" do
    upload = create :forum_upload, unreferenced_at: 25.hours.ago
    blob = upload.file.blob

    perform_enqueued_jobs { Forum::Upload::DeleteAbandoned.() }

    refute Forum::Upload.exists?(upload.id)
    refute ActiveStorage::Blob.exists?(blob.id)
    refute blob.service.exist?(blob.key)
  end

  test "keeps an upload made in the last day" do
    upload = create :forum_upload

    Forum::Upload::DeleteAbandoned.()

    assert Forum::Upload.exists?(upload.id)
  end

  test "keeps an upload that a post or a draft shows" do
    in_post = create :forum_upload, unreferenced_at: 3.days.ago
    in_draft = create :forum_upload, unreferenced_at: 3.days.ago
    create :forum_post, content_markdown: "![](#{in_post.url})"
    create :forum_draft, content_markdown: "![](#{in_draft.url})"

    Forum::Upload::DeleteAbandoned.()

    assert Forum::Upload.exists?(in_post.id)
    assert Forum::Upload.exists?(in_draft.id)
  end

  test "keeps an upload taken out of a draft in the last day" do
    upload = create :forum_upload, unreferenced_at: 3.days.ago
    draft = create :forum_draft, content_markdown: "![](#{upload.url})"
    draft.update!(content_markdown: "Changed my mind")

    Forum::Upload::DeleteAbandoned.()
    assert Forum::Upload.exists?(upload.id)

    travel 25.hours do
      Forum::Upload::DeleteAbandoned.()
    end
    refute Forum::Upload.exists?(upload.id)
  end

  test "the nightly job runs it" do
    Forum::Upload::DeleteAbandoned.expects(:call)

    DeleteAbandonedForumUploadsJob.perform_now
  end
end
