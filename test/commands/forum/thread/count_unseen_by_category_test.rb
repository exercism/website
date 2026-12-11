require "test_helper"

class Forum::Thread::CountUnseenByCategoryTest < ActiveSupport::TestCase
  test "adds up the unread and new threads, with those of subcategories" do
    user = create :user
    parent = Forum::Category.find(:support)
    child = Forum::Category.find(:support_translation)
    other = Forum::Category.find(:off_topic)
    create :forum_thread, category: parent
    unread = create :forum_thread, category: child
    2.times { create :forum_post, thread: unread }
    create :forum_thread_reading, :watched, user:, thread: unread, last_read_post_number: 1
    read = create :forum_thread, category: other
    create :forum_post, thread: read
    create :forum_thread_reading, :watched, user:, thread: read, last_read_post_number: 1
    create :forum_thread, category: other, created_at: 1.year.ago

    counts = Forum::Thread::CountUnseenByCategory.([parent, other], user)

    assert_equal({ all: 2, categories: { parent.id => 2, other.id => 0 } }, counts)
  end

  test "counts a restricted category only for those who can see it" do
    building = Forum::Category.find(:building)
    create :forum_thread, category: Forum::Category.find(:building_moderators)

    assert_equal 0, Forum::Thread::CountUnseenByCategory.([], create(:user))[:all]
    assert_equal({ all: 1, categories: { building.id => 1 } },
      Forum::Thread::CountUnseenByCategory.([building], create(:user, roles: [:moderator])))
  end

  test "adds up the counts it is given" do
    user = create :user
    parent = Forum::Category.find(:support)
    other = Forum::Category.find(:off_topic)
    per_category = { "unread" => { "support_translation" => 2 }, "new" => { "support" => 1, "programming" => 4 } }

    counts = assert_no_queries { Forum::Thread::CountUnseenByCategory.([parent, other], user, per_category:) }

    assert_equal({ all: 7, categories: { parent.id => 3, other.id => 0 } }, counts)
  end

  test "is nil for a signed-out visitor" do
    assert_nil Forum::Thread::CountUnseenByCategory.([], nil)
  end
end
