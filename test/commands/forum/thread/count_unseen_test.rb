require "test_helper"

class Forum::Thread::CountUnseenTest < ActiveSupport::TestCase
  test "counts each list, with the other filters applied" do
    user = create :user
    category = Forum::Category.find(:programming)
    create(:forum_thread, category:)
    create :forum_thread
    unread = create(:forum_thread, category:)
    2.times { create :forum_post, thread: unread }
    create :forum_thread_reading, :watched, user:, thread: unread, last_read_post_number: 1

    assert_equal({ "unread" => 1, "new" => 2 }, Forum::Thread::CountUnseen.(user))
    assert_equal({ "unread" => 1, "new" => 1 }, Forum::Thread::CountUnseen.(user, category:))
    assert_equal({ "unread" => 0, "new" => 0 }, Forum::Thread::CountUnseen.(user, category:, status: "resolved"))
  end

  test "adds up the counts per category when the list is filtered by no more than its category" do
    user = create :user
    category = Forum::Category.find(:support)
    per_category = {
      "unread" => { "support" => 1, "support_translation" => 2, "off_topic" => 4 },
      "new" => { "support_account" => 3 }
    }

    assert_no_queries do
      assert_equal({ "unread" => 7, "new" => 3 }, Forum::Thread::CountUnseen.(user, per_category:))
      assert_equal({ "unread" => 3, "new" => 3 }, Forum::Thread::CountUnseen.(user, category:, per_category:))
    end
  end

  test "counts the lists itself when they have other filters" do
    user = create :user
    category = Forum::Category.find(:programming)
    create(:forum_thread, category:)
    per_category = { "unread" => {}, "new" => { "programming" => 5 } }

    assert_equal({ "unread" => 0, "new" => 1 },
      Forum::Thread::CountUnseen.(user, category:, track: Forum::Thread::Filter::GENERAL, per_category:))
    assert_equal({ "unread" => 0, "new" => 0 }, Forum::Thread::CountUnseen.(user, category:, status: "resolved", per_category:))
    assert_equal({ "unread" => 0, "new" => 0 }, Forum::Thread::CountUnseen.(user, category:, mine: ["started"], per_category:))
  end

  test "is nil for a signed-out visitor" do
    assert_nil Forum::Thread::CountUnseen.(nil)
  end
end
