require "test_helper"

class Forum::ThreadTest < ActiveSupport::TestCase
  test "sets a slug from the title" do
    thread = create :forum_thread, title: "Why won't my Ruby code compile?"

    assert_equal "why-won-t-my-ruby-code-compile", thread.slug
  end

  test "unread_count_for" do
    thread = create :forum_thread
    3.times { create :forum_post, thread: }
    thread.reload

    assert_equal 0, thread.unread_count_for(nil)
    assert_equal 2, thread.unread_count_for(build(:forum_thread_reading, last_read_post_number: 1))
    assert_equal 0, thread.unread_count_for(build(:forum_thread_reading, last_read_post_number: 3))
  end

  test "new_for_user? holds for recent threads without a reading" do
    thread = create :forum_thread
    old_thread = create :forum_thread, created_at: 15.days.ago

    assert thread.new_for_user?(nil)
    refute thread.new_for_user?(build(:forum_thread_reading))
    refute old_thread.new_for_user?(nil)
  end

  test "page_for_post_number" do
    thread = create :forum_thread, posts_count: 45

    assert_equal 1, thread.page_for_post_number(1, per: 20)
    assert_equal 1, thread.page_for_post_number(20, per: 20)
    assert_equal 2, thread.page_for_post_number(21, per: 20)
    assert_equal 3, thread.page_for_post_number(99, per: 20)
    assert_equal 1, thread.page_for_post_number(0, per: 20)
  end

  test "solution_markable_by? the author and staff" do
    author = create :user
    thread = create :forum_thread, user: author

    assert thread.solution_markable_by?(author)
    assert thread.solution_markable_by?(create(:user, roles: [:admin]))
    refute thread.solution_markable_by?(create(:user))
    refute thread.solution_markable_by?(nil)
  end

  test "latest_first puts pinned threads first" do
    old = create :forum_thread, last_posted_at: 2.days.ago
    recent = create :forum_thread, last_posted_at: 1.hour.ago
    pinned = create :forum_thread, last_posted_at: 5.days.ago, pinned_at: 5.days.ago

    assert_equal [pinned, recent, old], Forum::Thread.latest_first.to_a
  end
end
