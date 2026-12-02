require "test_helper"

class Forum::Thread::MarkSolutionTest < ActiveSupport::TestCase
  test "marks and unmarks a reply" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    Forum::Thread::MarkSolution.(thread, reply)
    assert_equal reply, thread.reload.solution_post
    assert reply.solution?

    Forum::Thread::UnmarkSolution.(thread)
    refute thread.reload.solved?
  end

  test "rejects the opening post and posts from other threads" do
    thread = create :forum_thread
    opening = create(:forum_post, thread:)

    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkSolution.(thread, opening) }
    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkSolution.(thread, create(:forum_post, number: 2)) }
  end

  test "rejects a deleted post" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, deleted_at: Time.current

    assert_raises(Forum::PostDeletedError) { Forum::Thread::MarkSolution.(thread, reply) }
  end
end
