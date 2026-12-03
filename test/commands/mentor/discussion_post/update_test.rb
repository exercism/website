require "test_helper"

class Mentor::DiscussionPost::UpdateTest < ActiveJob::TestCase
  setup { create :user, :system }

  test "updates the post and queues a check for an untrusted author" do
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :approved

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: post }]) { assert Mentor::DiscussionPost::Update.(post, "New text") }

    post.reload
    assert_equal "New text", post.content_markdown
    assert post.moderation_unchecked_presume_unsafe?
  end

  test "does not check a post whose text did not change" do
    post = create :mentor_discussion_post, author: create(:user, roles: [])

    assert_no_enqueued_jobs { Mentor::DiscussionPost::Update.(post, post.content_markdown) }
  end

  test "returns false for invalid text" do
    post = create :mentor_discussion_post

    refute Mentor::DiscussionPost::Update.(post, "")
  end
end
