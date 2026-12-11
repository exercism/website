require "test_helper"

class Forum::DiscourseImport::ImportNotificationsTest < ActiveSupport::TestCase
  include DiscourseImportHelpers
  include ActionMailer::TestHelper

  setup do
    create_discourse_schema!
    create :user, :system
    create :user, :ghost
    @alice = create :user, handle: "alice"
    @bob = create :user, handle: "bob"
    @carol = create :user, handle: "carol"
    link_discourse_user!(1, @alice)
    link_discourse_user!(2, @bob)
    link_discourse_user!(3, @carol)

    insert_discourse_category!(5, "programming")
    insert_discourse_category!(10, "ruby", parent_category_id: 5)
    insert_discourse_category!(661, "bootcamp")
    insert_discourse_category!(662, "level-1", parent_category_id: 661)
    insert_discourse_category!(7, "staff")
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_post!(1, 2, user_id: 2)
    insert_post!(1, 3, user_id: 1)
  end

  test "imports unread mentions, quotes, replies, new posts and new threads as unread, with no email" do
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 2) # mentioned
    insert_notification!(3, user_id: 2, topic_id: 1, post_number: 3) # quoted
    insert_notification!(2, user_id: 1, topic_id: 1, post_number: 2) # replied
    insert_notification!(17, user_id: 2, topic_id: 1, post_number: 1) # watching first post

    stats = run!

    mention, quote, reply, thread = User::Notification.order(:id).to_a
    assert_equal [User::Notifications::ForumMentionNotification, @carol, 2], [mention.class, mention.user, mention.post.number]
    assert_equal [User::Notifications::ForumMentionNotification, @bob, 3], [quote.class, quote.user, quote.post.number]
    assert_equal [User::Notifications::ForumPostNotification, @alice, 2], [reply.class, reply.user, reply.post.number]
    assert_equal [User::Notifications::ForumThreadNotification, @bob], [thread.class, thread.user]
    assert_equal Forum::Thread.find(1), thread.thread
    assert(User::Notification.all.all? { |notification| notification.unread? && notification.email_skipped? })
    assert_equal 1.week.ago.to_date, mention.created_at.to_date
    assert_equal({ forum_mention: 2, forum_post: 1, forum_thread: 1 }, stats[:notifications_imported])
  end

  test "a new post about an opening post becomes a new thread, with the category the user watches" do
    Forum::CategoryWatch.create!(user: @carol, category: Forum::Category.find("programming"))
    insert_notification!(9, user_id: 3, topic_id: 1, post_number: 1)
    insert_notification!(9, user_id: 2, topic_id: 1, post_number: 3)

    run!

    thread = User::Notifications::ForumThreadNotification.sole
    assert_equal [@carol, "programming"], [thread.user, thread.watched_category_key]
    assert_equal @bob, User::Notifications::ForumPostNotification.sole.user
  end

  test "leaves out read notifications, other types and notifications about what wasn't imported" do
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 2, read: true)
    insert_notification!(5, user_id: 3, topic_id: 1, post_number: 2) # liked
    insert_notification!(6, user_id: 3, topic_id: 1, post_number: 2) # private message
    insert_notification!(12, user_id: 3) # granted badge
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 99)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 7)
    insert_notification!(1, user_id: 3, topic_id: 2, post_number: 1)
    insert_notification!(1, user_id: 99, topic_id: 1, post_number: 2)

    stats = run!

    assert_equal 0, User::Notification.count
    assert_equal 3, stats[:notifications_left_out]
  end

  test "leaves out threads the user muted or can't see, and their own posts" do
    insert_discourse!(:topic_users, user_id: 3, topic_id: 1, notification_level: 0)
    insert_notification!(2, user_id: 3, topic_id: 1, post_number: 2)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 662)
    insert_notification!(1, user_id: 2, topic_id: 2, post_number: 1)
    insert_notification!(2, user_id: 2, topic_id: 1, post_number: 2)

    stats = run!

    assert_equal 0, User::Notification.count
    assert_equal 3, stats[:notifications_left_out]
  end

  test "each post notifies once, and an unread notification holds back new posts in its thread" do
    insert_post!(1, 4, user_id: 2)
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 2)
    insert_notification!(2, user_id: 3, topic_id: 1, post_number: 2)
    insert_notification!(9, user_id: 1, topic_id: 1, post_number: 2)
    insert_notification!(9, user_id: 1, topic_id: 1, post_number: 4)

    run!

    assert_equal([[@carol, User::Notifications::ForumMentionNotification], [@alice, User::Notifications::ForumPostNotification]],
      User::Notification.order(:id).map { |notification| [notification.user, notification.class] })
    assert_equal 2, User::Notification.find_by(user: @alice).post.number
  end

  test "a notification about a post held for moderation waits with it" do
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 2)
    Forum::Post.any_instance.stubs(:holds_notifications?).returns(true)

    run!

    notification = User::Notification.sole
    assert notification.pending?
    assert notification.email_skipped?
  end

  test "sends no email and queues no notification jobs" do
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 2)
    insert_notification!(2, user_id: 1, topic_id: 1, post_number: 2)
    insert_notification!(17, user_id: 2, topic_id: 1, post_number: 1)
    # Creating the users in the setup queues their confirmation emails.
    clear_enqueued_jobs

    run!

    assert_equal 3, User::Notification.count
    notification_jobs = enqueued_jobs.select do |job|
      job["arguments"].first.to_s.start_with?("User::Notification::", "User::SendEmail")
    end
    assert_empty notification_jobs
    assert_no_emails { perform_enqueued_jobs }
    assert(User::Notification.all.all?(&:email_skipped?))
  end

  test "running again makes no notification twice, and one read here stays read" do
    insert_notification!(1, user_id: 3, topic_id: 1, post_number: 2)
    insert_notification!(17, user_id: 2, topic_id: 1, post_number: 1)
    run!
    User::Notification.find_by(user: @carol).read!

    stats = run!

    assert_equal 2, User::Notification.count
    assert User::Notification.find_by(user: @carol).read?
    assert_empty stats[:notifications_imported]
  end

  private
  def insert_post!(topic_id, post_number, user_id:)
    insert_discourse!(:posts, id: (topic_id * 100) + post_number, topic_id:, post_number:, user_id:, raw: "Post #{post_number}")
  end

  def insert_notification!(notification_type, user_id:, **values)
    insert_discourse!(:notifications, notification_type:, user_id:, **values)
  end

  def run! = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, topic_map_path: DISCOURSE_TOPIC_MAP)
end
