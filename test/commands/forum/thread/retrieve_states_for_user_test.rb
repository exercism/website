require "test_helper"

class Forum::Thread::RetrieveStatesForUserTest < ActiveSupport::TestCase
  test "returns each thread's state" do
    user = create :user
    read = create :forum_thread
    4.times { create :forum_post, thread: read }
    fresh = create :forum_thread
    2.times { create :forum_post, thread: fresh }
    staff_thread = create :forum_thread, category: Forum::Category.find(:building_moderators)
    create :forum_thread_reading, user:, thread: read, last_read_post_number: 1

    states = Forum::Thread::RetrieveStatesForUser.(user, [read.id, fresh.id, staff_thread.id])

    assert_equal({
      read.id => { last_read_post_number: 1, unread_count: 3, is_new: false },
      fresh.id => { last_read_post_number: nil, unread_count: 0, is_new: true }
    }, states)
  end

  test "counts the unread posts across the gaps that deleted posts leave, and leaves deleted threads out" do
    user = create :user
    thread = create :forum_thread
    posts = Array.new(4) { create :forum_post, thread: }
    Forum::Post::Delete.(posts[2])
    deleted = create :forum_thread
    Forum::Thread::Delete.(deleted)
    create :forum_thread_reading, user:, thread:, last_read_post_number: 1

    states = Forum::Thread::RetrieveStatesForUser.(user, [thread.id, deleted.id])

    assert_equal({ thread.id => { last_read_post_number: 1, unread_count: 2, is_new: false } }, states)
  end

  test "doesn't count a disabled author's reply, which the reader can't see, as unread" do
    user = create :user
    thread = create :forum_thread
    create(:forum_post, thread:)
    create :forum_post, thread:, user: create(:user, moderation_status: :disabled)
    create :forum_thread_reading, user:, thread:, last_read_post_number: 1

    states = Forum::Thread::RetrieveStatesForUser.(user, [thread.id])

    assert_equal 0, states.dig(thread.id, :unread_count)
  end

  test "counts a reply waiting for Jev as unread only for moderators" do
    member = create :user
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread
    create(:forum_post, thread:)
    create(:forum_post, thread:)
    create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    [member, moderator].each { |user| create(:forum_thread_reading, user:, thread:, last_read_post_number: 1) }

    assert_equal 1, Forum::Thread::RetrieveStatesForUser.(member, [thread.id]).dig(thread.id, :unread_count)
    assert_equal 2, Forum::Thread::RetrieveStatesForUser.(moderator, [thread.id]).dig(thread.id, :unread_count)
  end

  test "gives a moderator no unread count for a thread whose only unread post was deleted" do
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread
    create(:forum_post, thread:)
    create :forum_post, thread:, deleted_at: Time.current
    create(:forum_thread_reading, user: moderator, thread:, last_read_post_number: 1)

    assert_equal 0, Forum::Thread::RetrieveStatesForUser.(moderator, [thread.id]).dig(thread.id, :unread_count)
  end
end
