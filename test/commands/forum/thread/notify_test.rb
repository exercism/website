require "test_helper"

class Forum::Thread::NotifyTest < ActiveSupport::TestCase
  test "notifies the watchers of the thread's category and of its parent" do
    parent = Forum::Category.find(:support)
    area = Forum::Category.find(:support_translation)
    thread = create :forum_thread, category: area
    create(:forum_post, thread:, number: 1)
    parent_watcher = create(:forum_category_watch, category: parent).user
    area_watcher = create(:forum_category_watch, category: area).user
    both_watcher = create(:forum_category_watch, category: parent).user
    create(:forum_category_watch, category: area, user: both_watcher)

    Forum::Thread::Notify.(thread)

    notifications = User::Notifications::ForumThreadNotification.all.index_by(&:user)
    assert_equal [parent_watcher, area_watcher, both_watcher].sort_by(&:id), notifications.keys.sort_by(&:id)
    assert_equal thread, notifications[parent_watcher].thread
    assert_equal parent, notifications[parent_watcher].watched_category
    assert_equal area, notifications[area_watcher].watched_category
    assert_equal area, notifications[both_watcher].watched_category
    assert_equal 3, User::Notification.count
  end

  test "before the forum opens, a new thread notifies only admins" do
    close_forum!
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category:)
    create(:forum_post, thread:, number: 1)
    admin = create(:forum_category_watch, category:, user: create(:user, :admin)).user
    create(:forum_category_watch, category:)

    Forum::Thread::Notify.(thread)

    assert_equal admin, User::Notification.sole.user
  end

  test "Forum::Thread::Create queues it, and the author hears nothing" do
    category = Forum::Category.find(:programming)
    watcher = create(:forum_category_watch, category:).user
    author = create :user, roles: [:staff]
    create(:forum_category_watch, category:, user: author)

    thread = nil
    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "Forum::Thread::Notify" }) do
      thread = Forum::Thread::Create.(author, category, "Hello", "Hi everyone")
    end
    Forum::Thread::Notify.(thread)

    notification = User::Notification.sole
    User::Notification::Activate.(notification)

    assert_equal watcher, notification.user
    assert notification.reload.unread?
  end

  test "someone mentioned in the opening post who watches the category hears about both" do
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category:)
    alice = create :user, handle: "alice"
    create(:forum_category_watch, category:, user: alice)
    post = create(:forum_post, thread:, number: 1, user: create(:user, moderation_status: :approved), content_markdown: "Hi @alice")

    Forum::Post::Notify.(post)
    Forum::Thread::Notify.(thread)

    assert_equal %w[ForumMentionNotification ForumThreadNotification],
      User::Notification.where(user: alice).map { |n| n.class.name.demodulize }.sort
  end

  test "the Moderators area only notifies moderators" do
    category = Forum::Category.find(:building_moderators)
    thread = create(:forum_thread, category:)
    create(:forum_post, thread:, number: 1)
    moderator = create :user, roles: [:moderator]
    create(:forum_category_watch, category:, user: moderator)
    create(:forum_category_watch, category:)

    Forum::Thread::Notify.(thread)

    assert_equal [moderator], User::Notification.all.map(&:user)
  end

  test "a deleted opening post or a disabled author notifies nobody" do
    deleted = create :forum_thread
    create(:forum_post, thread: deleted, number: 1, deleted_at: Time.current)
    create(:forum_category_watch, category: deleted.category)
    disabled = create :forum_thread
    create(:forum_post, thread: disabled, number: 1, user: create(:user, moderation_status: :disabled))

    Forum::Thread::Notify.(deleted)
    Forum::Thread::Notify.(disabled)

    refute User::Notification.exists?
  end

  test "a thread held back for its opening post waits for the check, and goes out once the post is cleared" do
    category = Forum::Category.find(:programming)
    watcher = create(:forum_category_watch, category:).user
    thread = Forum::Thread::Create.(create(:user, roles: []), category, "Help with loops", "How do loops work?")
    refute thread.visible?

    Forum::Thread::Notify.(thread)
    notification = User::Notification.sole
    User::Notification::Activate.(notification)

    assert_equal watcher, notification.user
    assert notification.held_for_moderation?
    assert notification.reload.pending?

    Moderation::UpdateContentStatus.(thread.first_post, :checked)
    perform_notification_activations

    assert thread.reload.visible?
    assert notification.reload.unread?
  end

  test "a thread by an author in purgatory waits until the author is cleared" do
    category = Forum::Category.find(:programming)
    create(:forum_category_watch, category:)
    author = create :user, moderation_status: :purgatory
    thread = create(:forum_thread, category:, user: author)
    create(:forum_post, thread:, number: 1, user: author, moderation_status: :checked)

    Forum::Thread::Notify.(thread)
    notification = User::Notification.sole
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::UpdateUserStatus.(author, :approved, create(:user))
    perform_notification_activations

    assert notification.reload.unread?
  end
end
