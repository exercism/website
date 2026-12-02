require "test_helper"

class Forum::Thread::RetrieveTest < ActiveSupport::TestCase
  test "lists public threads, latest first" do
    old = create :forum_thread, last_posted_at: 2.days.ago
    recent = create :forum_thread, last_posted_at: 1.hour.ago
    create :forum_thread, category: create(:forum_category, :staff_only)

    assert_equal [recent, old], Forum::Thread::Retrieve.().to_a
  end

  test "orders by likes for top" do
    few = create :forum_thread, likes_count: 1
    many = create :forum_thread, likes_count: 9

    assert_equal [many, few], Forum::Thread::Retrieve.(order: "top").to_a
  end

  test "a category includes its subcategories" do
    parent = create :forum_category
    in_parent = create :forum_thread, category: parent, last_posted_at: 1.hour.ago
    in_child = create :forum_thread, category: create(:forum_category, parent:), last_posted_at: 2.hours.ago
    create :forum_thread

    assert_equal [in_parent, in_child], Forum::Thread::Retrieve.(category: parent).to_a
  end

  test "filters by tag" do
    tag = create :forum_tag
    tagged = create :forum_thread
    tagged.thread_tags.create!(tag:)
    create :forum_thread

    assert_equal [tagged], Forum::Thread::Retrieve.(tag:).to_a
  end

  test "includes a staff-only category when asked" do
    category = create :forum_category, :staff_only
    thread = create :forum_thread, category: category

    assert_equal [thread], Forum::Thread::Retrieve.(category:, include_staff_only: true).to_a
    assert_empty Forum::Thread::Retrieve.(category:).to_a
  end

  test "paginates" do
    3.times { create :forum_thread }

    threads = Forum::Thread::Retrieve.(page: 2, per: 2)
    assert_equal 1, threads.size
    assert_equal 3, threads.total_count
  end

  test "leaves out deleted threads" do
    thread = create :forum_thread
    create :forum_thread, deleted_at: Time.current

    assert_equal [thread], Forum::Thread::Retrieve.().to_a
  end
end
