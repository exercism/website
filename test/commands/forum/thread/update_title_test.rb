require "test_helper"

class Forum::Thread::UpdateTitleTest < ActiveSupport::TestCase
  test "renames the thread and its slug" do
    thread = create :forum_thread, title: "An old title"
    create :forum_post, thread:, user: thread.user

    Forum::Thread::UpdateTitle.(thread, "A new title")

    assert_equal "A new title", thread.reload.title
    assert_equal "a-new-title", thread.slug
  end

  test "the opening post goes through moderation again" do
    author = create :user, roles: []
    thread = create :forum_thread, user: author
    opening = create :forum_post, thread:, user: author, moderation_status: :checked

    Forum::Thread::UpdateTitle.(thread, "A new title")

    assert opening.reload.moderation_unchecked_presume_unsafe?
  end

  test "a title that hasn't changed is not checked again" do
    thread = create :forum_thread
    opening = create :forum_post, thread:, user: thread.user, moderation_status: :checked

    Forum::Thread::UpdateTitle.(thread, thread.title)

    assert opening.reload.moderation_checked?
  end

  test "a title that is too short is refused" do
    thread = create :forum_thread, title: "An old title"
    create :forum_post, thread:, user: thread.user

    assert_raises(ActiveRecord::RecordInvalid) { Forum::Thread::UpdateTitle.(thread, "Hi") }
    assert_equal "An old title", thread.reload.title
  end
end
