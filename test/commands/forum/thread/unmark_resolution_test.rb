require "test_helper"

class Forum::Thread::UnmarkResolutionTest < ActiveSupport::TestCase
  test "clears the answer and who marked it, and scores the thread again" do
    thread = create :forum_thread, reputation_awarded: true
    create(:forum_post, thread:, user: thread.user)
    answer = create(:forum_post, thread:)
    thread.update!(resolution_post: answer, resolution_marked_by: thread.user)

    Forum::Thread::UnmarkResolution.(thread)

    thread.reload
    assert_nil thread.resolution_post
    assert_nil thread.resolution_marked_by
    refute thread.reputation_awarded?
    assert Forum::Post.exists?(answer.id)
  end
end
