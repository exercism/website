require "test_helper"

class Mentor::Request::UpdateCommentTest < ActiveJob::TestCase
  setup { create :user, :system }

  test "updates the comment and queues a check for an untrusted student" do
    request = create :mentor_request

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: request }]) { assert Mentor::Request::UpdateComment.(request, "New text") }

    request.reload
    assert_equal "New text", request.comment_markdown
    assert request.moderation_unchecked_presume_unsafe?
  end

  test "returns false for an empty comment" do
    refute Mentor::Request::UpdateComment.(create(:mentor_request), "")
  end
end
