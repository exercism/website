require "test_helper"

class Forum::Post::NotifyWatchersTest < ActiveSupport::TestCase
  test "notifies the thread's watchers, but not the author" do
    thread = create :forum_thread
    author = create :user
    watcher = create :user
    create(:forum_thread_watch, thread:, user: author)
    create(:forum_thread_watch, thread:, user: watcher)
    post = create(:forum_post, thread:, user: author, number: 2)

    Forum::Post::NotifyWatchers.(post)

    notification = User::Notifications::ForumPostNotification.sole
    assert_equal watcher, notification.user
    assert_equal post, notification.post
    assert_nil notification.watched_category
  end

  test "notifies the watchers of the category and of its parent" do
    parent = Forum::Category.find(:support)
    area = Forum::Category.find(:support_translation)
    thread = create :forum_thread, category: area
    parent_watcher = create(:forum_category_watch, category: parent).user
    area_watcher = create(:forum_category_watch, category: area).user
    post = create(:forum_post, thread:)

    Forum::Post::NotifyWatchers.(post)

    notifications = User::Notifications::ForumPostNotification.all.index_by(&:user)
    assert_equal [area_watcher, parent_watcher].sort_by(&:id), notifications.keys.sort_by(&:id)
    assert_equal parent, notifications[parent_watcher].watched_category
    assert_equal area, notifications[area_watcher].watched_category
  end

  test "someone who watches the thread and its category hears once, about the thread" do
    thread = create :forum_thread
    user = create :user
    create(:forum_thread_watch, thread:, user:)
    create(:forum_category_watch, category: thread.category, user:)

    Forum::Post::NotifyWatchers.(create(:forum_post, thread:))

    notification = User::Notifications::ForumPostNotification.sole
    assert_equal user, notification.user
    assert_nil notification.watched_category
  end

  test "a muted thread stays quiet for a category's watchers" do
    thread = create :forum_thread
    user = create(:forum_category_watch, category: thread.category).user
    create(:forum_thread_watch, thread:, user:, watching: false)

    Forum::Post::NotifyWatchers.(create(:forum_post, thread:))

    refute User::Notifications::ForumPostNotification.exists?
  end

  test "a new thread notifies its category's watchers" do
    category = Forum::Category.find(:programming)
    watcher = create(:forum_category_watch, category:).user
    author = create :user

    thread = Forum::Thread::Create.(author, category, "Hello", "Hi everyone")
    Forum::Post::NotifyWatchers.(thread.first_post)

    assert_equal [watcher], User::Notifications::ForumPostNotification.all.map(&:user)
  end

  test "a post held for moderation notifies the watchers, and the notification waits for the check" do
    thread = create :forum_thread
    watcher = create(:forum_thread_watch, thread:).user
    post = create(:forum_post, thread:, number: 2, moderation_status: :unchecked_presume_unsafe)

    Forum::Post::NotifyWatchers.(post)

    notification = User::Notifications::ForumPostNotification.find_by!(user: watcher)
    assert notification.held_for_moderation?
  end

  test "the Moderators area only notifies moderators" do
    category = Forum::Category.find(:building_moderators)
    thread = create(:forum_thread, category:)
    moderator = create :user, roles: [:moderator]
    create(:forum_category_watch, category:, user: moderator)
    create(:forum_category_watch, category:)

    Forum::Post::NotifyWatchers.(create(:forum_post, thread:))

    assert_equal [moderator], User::Notifications::ForumPostNotification.all.map(&:user)
  end

  test "deleted posts and threads notify nobody" do
    thread = create :forum_thread
    create(:forum_thread_watch, thread:)

    Forum::Post::NotifyWatchers.(create(:forum_post, thread:, deleted_at: Time.current))
    thread.update!(deleted_at: Time.current)
    Forum::Post::NotifyWatchers.(create(:forum_post, thread:))

    refute User::Notifications::ForumPostNotification.exists?
  end

  test "a busy thread notifies once until the user reads it" do
    thread = create :forum_thread
    user = create(:forum_thread_watch, thread:).user

    Forum::Post::NotifyWatchers.(create(:forum_post, thread:, number: 2))
    Forum::Post::NotifyWatchers.(create(:forum_post, thread:, number: 3))
    assert_equal 1, User::Notifications::ForumPostNotification.count

    Forum::Thread::UpdateReading.(thread.reload, user, 3)
    Forum::Post::NotifyWatchers.(create(:forum_post, thread:, number: 4))
    assert_equal 2, User::Notifications::ForumPostNotification.count
  end
end
