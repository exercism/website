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
    assert_equal_arrays [parent_watcher, area_watcher, both_watcher], notifications.keys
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

    assert_equal_arrays(%w[ForumMentionNotification ForumThreadNotification],
      User::Notification.where(user: alice).map { |n| n.class.name.demodulize })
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

  test "a watch on a filtered list only hears about the threads in that list" do
    ruby = create :track
    bob = create(:practice_exercise, track: ruby)
    rust = create :track, slug: "rust"
    building = Forum::Category.find(:building)
    ruby_watcher = create(:forum_category_watch, category: building, track: ruby).user
    bob_watcher = create(:forum_category_watch, category: building, track: ruby, exercise: bob).user
    general_watcher = create(:forum_category_watch, category: building, general: true).user
    whole_watcher = create(:forum_category_watch, category: building).user
    create(:forum_category_watch, category: Forum::Category.find(:programming), track: ruby)

    assert_equal_arrays [ruby_watcher, whole_watcher], notified(category: building, track: ruby)
    assert_equal_arrays [ruby_watcher, bob_watcher, whole_watcher], notified(category: building, track: ruby, exercise: bob)
    assert_equal_arrays [whole_watcher], notified(category: building, track: rust)
    assert_equal_arrays [general_watcher, whole_watcher], notified(category: building)
  end

  test "a watch on a language's list only hears about threads in that language" do
    category = Forum::Category.find(:support_translation)
    german_watcher = create(:forum_category_watch, category:, locale: "de").user

    assert_equal_arrays [german_watcher], notified(category:, locale: "de")
    assert_empty notified(category:, locale: "hu")
    assert_empty notified(category:)
  end

  test "someone whose watches all match hears once, from the narrowest one" do
    track = create :track
    exercise = create(:practice_exercise, track:)
    category = Forum::Category.find(:programming)
    user = create :user
    create(:forum_category_watch, user:, category:, track:, exercise:)
    create(:forum_category_watch, user:, category:)
    create(:forum_category_watch, user:, category:, track:)

    assert_equal_arrays [user], notified(category:, track:, exercise:)

    notification = User::Notification.sole
    assert_equal category, notification.watched_category
    assert_equal({ track_id: track.id, exercise_id: exercise.id }, notification.watched_filter)
  end

  private
  def notified(**)
    thread = create(:forum_thread, **)
    create(:forum_post, thread:, number: 1)
    Forum::Thread::Notify.(thread)
    User::Notification.all.select { |notification| notification.thread == thread }.map(&:user)
  end
end
