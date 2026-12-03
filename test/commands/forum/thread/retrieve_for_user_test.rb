require "test_helper"

class Forum::Thread::RetrieveForUserTest < ActiveSupport::TestCase
  test "unread lists read threads with newer posts" do
    user = create :user
    unread = create :forum_thread
    3.times { create :forum_post, thread: unread }
    read = create :forum_thread
    2.times { create :forum_post, thread: read }
    create :forum_thread
    create :forum_thread_reading, user:, thread: unread, last_read_post_number: 1
    create :forum_thread_reading, user:, thread: read, last_read_post_number: 2

    assert_equal [unread], Forum::Thread::RetrieveForUser.(user, "unread").to_a
  end

  test "new lists recent threads the user has not opened" do
    user = create :user
    fresh = create :forum_thread
    opened = create :forum_thread
    create :forum_thread, created_at: 15.days.ago
    create :forum_thread_reading, user:, thread: opened

    assert_equal [fresh], Forum::Thread::RetrieveForUser.(user, "new").to_a
  end

  test "staff-only threads are listed for moderators only" do
    staff_thread = create :forum_thread, category: create(:forum_category, :staff_only)

    assert_empty Forum::Thread::RetrieveForUser.(create(:user), "new").to_a
    assert_equal [staff_thread], Forum::Thread::RetrieveForUser.(create(:user, roles: [:moderator]), "new").to_a
  end

  test "unread skips deleted posts and deleted threads" do
    user = create :user
    only_deleted_after = create :forum_thread
    2.times { create :forum_post, thread: only_deleted_after }
    create :forum_post, thread: only_deleted_after, deleted_at: Time.current
    deleted = create :forum_thread, deleted_at: Time.current
    2.times { create :forum_post, thread: deleted }
    create :forum_thread_reading, user:, thread: only_deleted_after, last_read_post_number: 2
    create :forum_thread_reading, user:, thread: deleted, last_read_post_number: 1

    assert_empty Forum::Thread::RetrieveForUser.(user, "unread").to_a
  end
end
