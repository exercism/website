require "test_helper"

class Forum::Thread::MarkResolutionTest < ActiveSupport::TestCase
  test "marks and unmarks a reply" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    moderator = create :user, roles: [:moderator]

    Forum::Thread::MarkResolution.(thread, reply, moderator)
    assert_equal reply, thread.reload.resolution_post
    assert_equal moderator, thread.resolution_marked_by
    assert reply.resolution?

    Forum::Thread::UnmarkResolution.(thread)
    refute thread.reload.resolved?
    assert_nil thread.resolution_marked_by
  end

  test "rejects the opening post and posts from other threads" do
    thread = create :forum_thread
    opening = create(:forum_post, thread:)

    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkResolution.(thread, opening, thread.user) }
    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkResolution.(thread, create(:forum_post, number: 2), thread.user) }
  end

  test "rejects a deleted post" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, deleted_at: Time.current

    assert_raises(Forum::PostDeletedError) { Forum::Thread::MarkResolution.(thread, reply, thread.user) }
  end
end
