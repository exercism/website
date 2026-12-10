require "test_helper"

class Forum::Post::NotifyTest < ActiveSupport::TestCase
  test "a reply notifies the thread's watchers, but not the author" do
    thread = create :forum_thread
    author = create :user
    watcher = create :user
    create(:forum_thread_watch, thread:, user: author)
    create(:forum_thread_watch, thread:, user: watcher)
    post = create(:forum_post, thread:, user: author, number: 2)

    Forum::Post::Notify.(post)

    notification = User::Notification.sole
    assert_instance_of User::Notifications::ForumPostNotification, notification
    assert_equal watcher, notification.user
    assert_equal post, notification.post
  end

  test "a new thread notifies the watchers of its category and of its parent" do
    parent = Forum::Category.find(:support)
    area = Forum::Category.find(:support_translation)
    thread = create :forum_thread, category: area
    parent_watcher = create(:forum_category_watch, category: parent).user
    area_watcher = create(:forum_category_watch, category: area).user
    both_watcher = create(:forum_category_watch, category: parent).user
    create(:forum_category_watch, category: area, user: both_watcher)

    Forum::Post::Notify.(create(:forum_post, thread:, number: 1))

    notifications = User::Notifications::ForumThreadNotification.all.index_by(&:user)
    assert_equal [parent_watcher, area_watcher, both_watcher].sort_by(&:id), notifications.keys.sort_by(&:id)
    assert_equal parent, notifications[parent_watcher].watched_category
    assert_equal area, notifications[area_watcher].watched_category
    assert_equal area, notifications[both_watcher].watched_category
    assert_equal 3, User::Notification.count
  end

  test "a reply doesn't notify the category's watchers" do
    thread = create :forum_thread
    create(:forum_category_watch, category: thread.category)

    Forum::Post::Notify.(create(:forum_post, thread:, number: 2))

    refute User::Notification.exists?
  end

  test "a new thread made with Forum::Thread::Create notifies its category's watchers" do
    category = Forum::Category.find(:programming)
    watcher = create(:forum_category_watch, category:).user
    author = create :user

    thread = Forum::Thread::Create.(author, category, "Hello", "Hi everyone")
    Forum::Post::Notify.(thread.first_post)

    assert_equal [watcher], User::Notifications::ForumThreadNotification.all.map(&:user)
    assert_equal 1, User::Notification.count
  end

  test "a post notifies everyone it mentions, whether or not they watch the thread" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    create :user, handle: "carol"
    create(:forum_thread_watch, thread:, user: bob)
    post = create(:forum_post, thread:, number: 2, content_markdown: "Thanks @alice and @Bob, but not `@carol` in code")

    Forum::Post::Notify.(post)

    assert_equal [alice, bob].sort_by(&:id), User::Notifications::ForumMentionNotification.all.map(&:user).sort_by(&:id)
    assert_equal 2, User::Notification.count
  end

  test "each person hears about a post once: a mention beats a new thread, which beats a new post" do
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category:)
    mentioned = create :user, handle: "mentioned"
    category_watcher = create :user
    [mentioned, category_watcher].each do |user|
      create(:forum_category_watch, category:, user:)
      create(:forum_thread_watch, thread:, user:)
    end
    post = create(:forum_post, thread:, number: 1, content_markdown: "Hi @mentioned")

    Forum::Post::Notify.(post)

    assert_instance_of User::Notifications::ForumMentionNotification, User::Notification.find_by!(user: mentioned)
    assert_instance_of User::Notifications::ForumThreadNotification, User::Notification.find_by!(user: category_watcher)
    assert_equal 2, User::Notification.count
  end

  test "a mention in a thread the person muted sends nothing" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    create(:forum_thread_watch, thread:, user: alice, watching: false)

    Forum::Post::Notify.(create(:forum_post, thread:, number: 2, content_markdown: "Hi @alice"))

    refute User::Notification.exists?
  end

  test "a mention isn't held back by an unread notification about the thread" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    create(:forum_thread_watch, thread:, user: alice)

    Forum::Post::Notify.(create(:forum_post, thread:, number: 2))
    Forum::Post::Notify.(create(:forum_post, thread:, number: 3))
    Forum::Post::Notify.(create(:forum_post, thread:, number: 4, content_markdown: "Over to you, @alice"))

    assert_equal 1, User::Notifications::ForumPostNotification.count
    assert_equal 1, User::Notifications::ForumMentionNotification.count
  end

  test "an edit notifies only the people it mentions for the first time" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    carol = create :user, handle: "carol"
    create(:forum_thread_watch, thread:, user: carol)
    post = create(:forum_post, thread:, number: 2, content_markdown: "Hi @alice")
    Forum::Post::Notify.(post)

    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "Forum::Post::NotifyMentionedUsers" }) do
      Forum::Post::Update.(post, post.user, "Hi @alice, @bob and @carol")
    end
    Forum::Post::NotifyMentionedUsers.(post.reload)

    assert_equal [alice, bob].sort_by(&:id), User::Notifications::ForumMentionNotification.all.map(&:user).sort_by(&:id)
    assert_equal [carol], User::Notifications::ForumPostNotification.all.map(&:user)
    assert_equal 3, User::Notification.count
  end

  test "a post held for moderation notifies people, and the notification waits for the check" do
    thread = create :forum_thread
    watcher = create(:forum_thread_watch, thread:).user
    post = create(:forum_post, thread:, number: 2, moderation_status: :unchecked_presume_unsafe)

    Forum::Post::Notify.(post)

    assert User::Notification.find_by!(user: watcher).held_for_moderation?
  end

  test "the Moderators area only notifies moderators" do
    category = Forum::Category.find(:building_moderators)
    thread = create(:forum_thread, category:)
    moderator = create :user, roles: [:moderator]
    create(:forum_category_watch, category:, user: moderator)
    create(:forum_category_watch, category:)
    create :user, handle: "outsider"

    Forum::Post::Notify.(create(:forum_post, thread:, number: 1, content_markdown: "Hi @outsider"))

    assert_equal [moderator], User::Notification.all.map(&:user)
  end

  test "a deleted opening post notifies nobody" do
    thread = create :forum_thread
    create(:forum_thread_watch, thread:)
    create(:forum_category_watch, category: thread.category)
    create :user, handle: "alice"

    Forum::Post::Notify.(create(:forum_post, thread:, number: 1, deleted_at: Time.current, content_markdown: "Hi @alice"))

    refute User::Notification.exists?
  end

  test "a post deleted before the job runs notifies nobody" do
    thread = create :forum_thread
    create(:forum_thread_watch, thread:)
    post = create(:forum_post, thread:, number: 2)

    Forum::Post::Notify.defer(post)
    Forum::Post::Delete.(post)
    perform_enqueued_jobs(only: MandateJob)

    refute User::Notification.exists?
  end

  test "a disabled author's post notifies nobody" do
    thread = create :forum_thread
    create(:forum_thread_watch, thread:)
    create :user, handle: "alice"
    author = create :user, moderation_status: :disabled

    Forum::Post::Notify.(create(:forum_post, thread:, number: 2, user: author, content_markdown: "Hi @alice"))

    refute User::Notification.exists?
  end

  test "a reply in a thread held back from others notifies only those who can see the thread" do
    thread_author = create :user
    thread = create(:forum_thread, user: thread_author)
    create(:forum_post, thread:, number: 1, user: thread_author, moderation_status: :flagged)
    create(:forum_thread_watch, thread:)
    create(:forum_thread_watch, thread:, user: thread_author)
    moderator = create :user, roles: [:moderator]
    create(:forum_thread_watch, thread:, user: moderator)

    # A reply by the thread's own author doesn't bring the thread back into lists.
    Forum::Post::Notify.(create(:forum_post, thread:, number: 2, user: thread_author))

    refute thread.reload.visible?
    assert_equal [moderator], User::Notification.all.map(&:user)
  end

  test "a busy thread notifies once until the user reads it" do
    thread = create :forum_thread
    user = create(:forum_thread_watch, thread:).user

    Forum::Post::Notify.(create(:forum_post, thread:, number: 2))
    Forum::Post::Notify.(create(:forum_post, thread:, number: 3))
    assert_equal 1, User::Notifications::ForumPostNotification.count

    Forum::Thread::UpdateReading.(thread.reload, user, 3)
    Forum::Post::Notify.(create(:forum_post, thread:, number: 4))
    assert_equal 2, User::Notifications::ForumPostNotification.count
  end
end
