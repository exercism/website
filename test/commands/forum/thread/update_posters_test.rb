require "test_helper"

class Forum::Thread::UpdatePostersTest < ActiveSupport::TestCase
  test "lists the starter, the most frequent posters and the last poster, up to five" do
    starter, frequent, second, third, fourth, last = Array.new(6) { create :user }
    thread = create :forum_thread, user: starter
    [starter, fourth, third, frequent, third, frequent, frequent, second, second, fourth, last].each do |user|
      Forum::Post::Create.(thread, user, "Hello")
    end
    perform_enqueued_jobs

    assert_equal [starter, frequent, fourth, third, last].map(&:id), thread.reload.participant_ids
    assert_equal last, thread.last_post_user
  end

  test "leaves out deleted posts and posts by disabled authors" do
    starter, deleted, disabled = Array.new(3) { create :user }
    thread = create :forum_thread, user: starter
    Forum::Post::Create.(thread, starter, "Hello")
    deleted_post = Forum::Post::Create.(thread, deleted, "Hello")
    Forum::Post::Create.(thread, disabled, "Hello")

    Forum::Post::Delete.(deleted_post)
    disabled.update_column(:moderation_status, :disabled)
    Forum::Thread::UpdatePosters.(thread)

    assert_equal [starter.id], thread.reload.participant_ids
    assert_equal starter, thread.last_post_user
  end
end
