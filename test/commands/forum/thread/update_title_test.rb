require "test_helper"

class Forum::Thread::UpdateTitleTest < ActiveSupport::TestCase
  test "renames the thread and its slug" do
    thread = create :forum_thread, title: "An old title"
    create :forum_post, thread:, user: thread.user

    Forum::Thread::UpdateTitle.(thread, "A new title")

    assert_equal "A new title", thread.reload.title
    assert_equal "a-new-title", thread.slug
  end

  test "a new title doesn't hide the thread or its opening post" do
    author = create :user, roles: []
    thread = create :forum_thread, user: author
    opening = create :forum_post, thread:, user: author, moderation_status: :checked
    create :forum_post, thread:, user: create(:user)

    Forum::Thread::UpdateTitle.(thread, "A new title")

    assert opening.reload.moderation_checked?
    assert thread.reload.visible?
  end

  test "a title that is too short is refused" do
    thread = create :forum_thread, title: "An old title"
    create :forum_post, thread:, user: thread.user

    assert_raises(ActiveRecord::RecordInvalid) { Forum::Thread::UpdateTitle.(thread, "Hi") }
    assert_equal "An old title", thread.reload.title
  end
end
