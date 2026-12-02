require "test_helper"

class Forum::Thread::MarkResolutionTest < ActiveSupport::TestCase
  test "marks and unmarks a reply" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    Forum::Thread::MarkResolution.(thread, reply)
    assert_equal reply, thread.reload.resolution_post
    assert reply.resolution?

    Forum::Thread::UnmarkResolution.(thread)
    refute thread.reload.resolved?
  end

  test "rejects the opening post and posts from other threads" do
    thread = create :forum_thread
    opening = create(:forum_post, thread:)

    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkResolution.(thread, opening) }
    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkResolution.(thread, create(:forum_post, number: 2)) }
  end

  test "rejects a deleted post" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, deleted_at: Time.current

    assert_raises(Forum::PostDeletedError) { Forum::Thread::MarkResolution.(thread, reply) }
  end
end
