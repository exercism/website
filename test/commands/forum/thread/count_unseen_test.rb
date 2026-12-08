require "test_helper"

class Forum::Thread::CountUnseenTest < ActiveSupport::TestCase
  test "counts each list, with the other filters applied" do
    user = create :user
    category = Forum::Category.find(:programming)
    create(:forum_thread, category:)
    create :forum_thread
    unread = create(:forum_thread, category:)
    2.times { create :forum_post, thread: unread }
    create :forum_thread_reading, user:, thread: unread, last_read_post_number: 1

    assert_equal({ "unread" => 1, "new" => 2 }, Forum::Thread::CountUnseen.(user))
    assert_equal({ "unread" => 1, "new" => 1 }, Forum::Thread::CountUnseen.(user, category:))
    assert_equal({ "unread" => 0, "new" => 0 }, Forum::Thread::CountUnseen.(user, category:, status: "solved"))
  end

  test "is nil for a signed-out visitor" do
    assert_nil Forum::Thread::CountUnseen.(nil)
  end
end
