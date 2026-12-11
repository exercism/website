require "test_helper"

class Forum::Thread::CountUnseenPerCategoryTest < ActiveSupport::TestCase
  test "counts the unread and new threads in each thread's own category" do
    user = create :user
    create :forum_thread, category: Forum::Category.find(:support)
    unread = create :forum_thread, category: Forum::Category.find(:support_translation), created_at: 1.year.ago
    2.times { create :forum_post, thread: unread }
    create :forum_thread_reading, :watched, user:, thread: unread, last_read_post_number: 1
    read = create :forum_thread, category: Forum::Category.find(:off_topic)
    create :forum_post, thread: read
    create :forum_thread_reading, :watched, user:, thread: read, last_read_post_number: 1

    assert_equal({ "unread" => { "support_translation" => 1 }, "new" => { "support" => 1 } },
      Forum::Thread::CountUnseenPerCategory.(user))
  end

  test "is nil for a signed-out visitor" do
    assert_nil Forum::Thread::CountUnseenPerCategory.(nil)
  end
end
