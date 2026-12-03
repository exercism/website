require "test_helper"

class Forum::ThreadTest < ActiveSupport::TestCase
  test "sets a slug from the title" do
    thread = create :forum_thread, title: "Why won't my Ruby code compile?"

    assert_equal "why-won-t-my-ruby-code-compile", thread.slug
  end

  test "last_post_number counts deleted posts" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    create :forum_post, thread:, deleted_at: Time.current

    assert_equal 2, thread.last_post_number
  end

  test "new_for_user? holds for recent threads without a reading" do
    thread = create :forum_thread
    old_thread = create :forum_thread, created_at: 15.days.ago

    assert thread.new_for_user?(nil)
    refute thread.new_for_user?(build(:forum_thread_reading))
    refute old_thread.new_for_user?(nil)
  end

  test "visible_to? hides a deleted thread from everyone but staff" do
    thread = create :forum_thread, deleted_at: Time.current

    assert thread.visible_to?(create(:user, roles: [:moderator]))
    refute thread.visible_to?(thread.user)
    refute thread.visible_to?(create(:user))
    refute thread.visible_to?(nil)
  end

  test "deletable_by? the author until someone else replies" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, user: thread.user)

    assert thread.deletable_by?(thread.user)
    refute thread.deletable_by?(create(:user))
    refute thread.deletable_by?(nil)

    reply = create(:forum_post, thread:)
    refute thread.deletable_by?(thread.user)

    reply.update!(deleted_at: Time.current)
    assert thread.deletable_by?(thread.user)
  end

  test "deletable_by? moderators, even after someone else replies" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    assert thread.deletable_by?(create(:user, roles: [:moderator]))
  end

  test "deletable_by? the author of a closed thread" do
    thread = create :forum_thread, closed_at: Time.current

    assert thread.deletable_by?(thread.user)
  end

  test "deletable_by? nobody once it is deleted" do
    thread = create :forum_thread, deleted_at: Time.current

    refute thread.deletable_by?(thread.user)
  end

  test "resolution_markable_by? nobody once it is deleted" do
    thread = create :forum_thread, deleted_at: Time.current

    refute thread.resolution_markable_by?(thread.user)
    refute thread.resolution_markable_by?(create(:user, roles: [:moderator]))
  end

  test "not_deleted leaves out deleted threads" do
    thread = create :forum_thread
    create :forum_thread, deleted_at: Time.current

    assert_equal [thread], Forum::Thread.not_deleted.to_a
  end

  test "resolution_markable_by? the author and staff" do
    author = create :user
    thread = create :forum_thread, user: author

    assert thread.resolution_markable_by?(author)
    assert thread.resolution_markable_by?(create(:user, roles: [:moderator]))
    refute thread.resolution_markable_by?(create(:user))
    refute thread.resolution_markable_by?(nil)
  end

  test "latest_first puts pinned threads first" do
    old = create :forum_thread, last_posted_at: 2.days.ago
    recent = create :forum_thread, last_posted_at: 1.hour.ago
    pinned = create :forum_thread, last_posted_at: 5.days.ago, pinned_at: 5.days.ago

    assert_equal [pinned, recent, old], Forum::Thread.latest_first.to_a
  end
end
