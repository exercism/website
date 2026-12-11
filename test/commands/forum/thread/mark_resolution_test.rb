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

  test "marking, changing or unmarking the answer means the thread is scored for reputation again" do
    thread = create :forum_thread, reputation_awarded: true
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    other_reply = create(:forum_post, thread:)

    Forum::Thread::MarkResolution.(thread, reply, thread.user)
    refute thread.reload.reputation_awarded?

    thread.update!(reputation_awarded: true)
    Forum::Thread::MarkResolution.(thread, other_reply, thread.user)
    refute thread.reload.reputation_awarded?

    thread.update!(reputation_awarded: true)
    Forum::Thread::UnmarkResolution.(thread)
    refute thread.reload.reputation_awarded?
  end

  test "refuses a post deleted meanwhile" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    Forum::Post.find(reply.id).destroy!

    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MarkResolution.(thread, reply, thread.user) }
    refute thread.reload.resolved?
  end
end
