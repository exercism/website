require "test_helper"

class Forum::Thread::UpdateReadingTest < ActiveSupport::TestCase
  test "creates a reading and counts a view" do
    thread = thread_with_posts(5)
    user = create :user

    reading = Forum::Thread::UpdateReading.(thread, user, 3)

    assert_equal 3, reading.last_read_post_number
    assert_equal 1, thread.reload.views_count
  end

  test "only moves forwards, and counts one view per user" do
    thread = thread_with_posts(5)
    user = create :user
    Forum::Thread::UpdateReading.(thread, user, 4)

    assert_equal 4, Forum::Thread::UpdateReading.(thread, user, 2).last_read_post_number
    assert_equal 5, Forum::Thread::UpdateReading.(thread, user, 5).last_read_post_number
    assert_equal 1, thread.reload.views_count
  end

  test "clamps to the thread's posts" do
    thread = thread_with_posts(2)

    assert_equal 2, Forum::Thread::UpdateReading.(thread, create(:user), 99).last_read_post_number
  end

  test "clamps to the last post number, with gaps" do
    thread = thread_with_posts(2)
    create(:forum_post, thread:, number: 5)

    assert_equal 5, Forum::Thread::UpdateReading.(thread, create(:user), 99).last_read_post_number
  end

  test "reading a thread marks its forum notifications read" do
    user = create :user
    post = create :forum_post, number: 2
    notification = create :forum_post_notification, user:, params: { post: }, status: :unread
    other = create :forum_post_notification, user:, status: :unread

    Forum::Thread::UpdateReading.(post.thread, user, 1)

    assert notification.reload.read?
    assert other.reload.unread?
  end

  test "reading a thread marks pending notifications read when the reader can see their post" do
    user = create :user
    post = create :forum_post, number: 2
    notification = create :forum_post_notification, user:, params: { post: }, status: :pending

    Forum::Thread::UpdateReading.(post.thread, user, 2)

    assert notification.reload.read?
  end

  test "a notification about a post held from the reader waits, shows once the post is cleared, and the next visit clears it" do
    user = create :user
    thread = create :forum_thread
    create :forum_post, thread:, number: 1
    post = create :forum_post, thread:, number: 2, moderation_status: :unchecked_presume_unsafe
    notification = create :forum_post_notification, user:, params: { post: }, status: :pending

    Forum::Thread::UpdateReading.(thread, user, 2)
    assert notification.reload.pending?

    Moderation::UpdateContentStatus.(post, :checked)
    perform_notification_activations
    assert notification.reload.unread?

    Forum::Thread::UpdateReading.(thread.reload, user, 2)
    assert notification.reload.read?
  end

  test "a new-thread notification waits while the opening post is held from the reader" do
    user = create :user
    thread = create :forum_thread
    post = create :forum_post, thread:, number: 1, moderation_status: :unchecked_presume_unsafe
    notification = create :forum_thread_notification, user:, params: { thread:, watched_category_key: thread.category.key },
      status: :pending

    Forum::Thread::UpdateReading.(thread, user, 1)

    assert_equal post, notification.reload.post
    assert notification.pending?
  end

  private
  def thread_with_posts(count)
    create(:forum_thread).tap { |thread| count.times { create :forum_post, thread: } }
  end
end
