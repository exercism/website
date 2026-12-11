require "test_helper"

class Forum::Post::NotifyTest < ActiveSupport::TestCase
  # An untrusted author's mentions notify nobody, and a new user is untrusted.
  def trusted_author = create(:user, moderation_status: :approved)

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

  test "a post doesn't notify the category's watchers, even a new thread's opening post" do
    thread = create :forum_thread
    create(:forum_category_watch, category: thread.category)

    Forum::Post::Notify.(create(:forum_post, thread:, number: 1))
    Forum::Post::Notify.(create(:forum_post, thread:, number: 2))

    refute User::Notification.exists?
  end

  test "a post notifies everyone it mentions, whether or not they watch the thread" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    create :user, handle: "carol"
    create(:forum_thread_watch, thread:, user: bob)
    post = create(:forum_post, thread:, user: trusted_author, number: 2,
      content_markdown: "Thanks @alice and @Bob, but not `@carol` in code")

    Forum::Post::Notify.(post)

    assert_equal [alice, bob].sort_by(&:id), User::Notifications::ForumMentionNotification.all.map(&:user).sort_by(&:id)
    assert_equal 2, User::Notification.count
  end

  test "each person hears about a post once: a mention beats a new post" do
    thread = create :forum_thread
    mentioned = create :user, handle: "mentioned"
    watcher = create :user
    [mentioned, watcher].each { |user| create(:forum_thread_watch, thread:, user:) }
    post = create(:forum_post, thread:, user: trusted_author, number: 2, content_markdown: "Hi @mentioned")

    Forum::Post::Notify.(post)

    assert_instance_of User::Notifications::ForumMentionNotification, User::Notification.find_by!(user: mentioned)
    assert_instance_of User::Notifications::ForumPostNotification, User::Notification.find_by!(user: watcher)
    assert_equal 2, User::Notification.count
  end

  test "before the forum opens, a post notifies only admins" do
    close_forum!
    thread = create :forum_thread
    admin = create :user, :admin, handle: "admin"
    member = create :user, handle: "member"
    [admin, member].each { |user| create(:forum_thread_watch, thread:, user:) }
    mentioned_admin = create :user, :admin, handle: "mentioned-admin"
    create :user, handle: "mentioned-member"
    post = create(:forum_post, thread:, user: trusted_author, number: 2,
      content_markdown: "Hi @mentioned-admin and @mentioned-member")

    Forum::Post::Notify.(post)

    assert_equal [admin, mentioned_admin].sort_by(&:id), User::Notification.all.map(&:user).sort_by(&:id)
  end

  test "a mention in a thread the person muted sends nothing" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    create(:forum_thread_watch, thread:, user: alice, watching: false)

    Forum::Post::Notify.(create(:forum_post, thread:, user: trusted_author, number: 2, content_markdown: "Hi @alice"))

    refute User::Notification.exists?
  end

  test "a mention isn't held back by an unread notification about the thread" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    create(:forum_thread_watch, thread:, user: alice)

    Forum::Post::Notify.(create(:forum_post, thread:, number: 2))
    Forum::Post::Notify.(create(:forum_post, thread:, number: 3))
    Forum::Post::Notify.(create(:forum_post, thread:, user: trusted_author, number: 4, content_markdown: "Over to you, @alice"))

    assert_equal 1, User::Notifications::ForumPostNotification.count
    assert_equal 1, User::Notifications::ForumMentionNotification.count
  end

  test "an edit notifies only the people it mentions for the first time" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    carol = create :user, handle: "carol"
    create(:forum_thread_watch, thread:, user: carol)
    post = create(:forum_post, thread:, user: trusted_author, number: 2, content_markdown: "Hi @alice")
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
    create(:forum_thread_watch, thread:, user: moderator)
    create(:forum_thread_watch, thread:)
    create :user, handle: "outsider"

    Forum::Post::Notify.(create(:forum_post, thread:, user: trusted_author, number: 2, content_markdown: "Hi @outsider"))

    assert_equal [moderator], User::Notification.all.map(&:user)
  end

  test "a deleted opening post notifies nobody" do
    thread = create :forum_thread
    create(:forum_thread_watch, thread:)
    create :user, handle: "alice"

    Forum::Post::Notify.(create(:forum_post, thread:, user: trusted_author, number: 1, deleted_at: Time.current,
      content_markdown: "Hi @alice"))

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

  test "only the first 10 people mentioned hear about it, and the rest still show as mentions" do
    thread = create :forum_thread
    users = Array.new(12) { |i| create :user, handle: "user#{i}" }
    content = (users.map { |user| "@#{user.handle}" } + ["@user0"]).join(" ")
    post = create(:forum_post, thread:, user: trusted_author, number: 2, content_markdown: content)

    Forum::Post::Notify.(post)

    assert_equal users.first(10).map(&:id).sort, User::Notifications::ForumMentionNotification.pluck(:user_id).sort
    assert_equal 12, Loofah.fragment(post.content_html).css(".mention").map(&:text).uniq.size
  end

  test "edits can't take a post past 10 mention notifications in total" do
    thread = create :forum_thread
    users = Array.new(15) { |i| create :user, handle: "user#{i}" }
    content_markdown = users.first(8).map { |user| "@#{user.handle}" }.join(" ")
    post = create(:forum_post, thread:, user: trusted_author, number: 2, content_markdown:)
    Forum::Post::Notify.(post)

    Forum::Post::Update.(post, post.user, users.last(7).map { |user| "@#{user.handle}" }.join(" "))
    Forum::Post::NotifyMentionedUsers.(post.reload)

    assert_equal (users.first(8) + users.last(7).first(2)).map(&:id).sort,
      User::Notifications::ForumMentionNotification.pluck(:user_id).sort
  end

  test "an untrusted author's mentions notify nobody, but the thread's watchers still hear about the post" do
    thread = create :forum_thread
    create :user, handle: "alice"
    watcher = create(:forum_thread_watch, thread:).user
    author = create :user, roles: []
    post = create(:forum_post, thread:, number: 2, user: author, content_markdown: "Hi @alice",
      moderation_status: :unchecked_presume_unsafe)

    Forum::Post::Notify.(post)
    Forum::Post::NotifyMentionedUsers.(post)
    Moderation::UpdateContentStatus.(post, :checked)

    assert_equal [watcher], User::Notification.all.map(&:user)
    assert_instance_of User::Notifications::ForumPostNotification, User::Notification.sole
  end
end
