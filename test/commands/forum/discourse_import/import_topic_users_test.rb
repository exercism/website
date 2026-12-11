require "test_helper"

class Forum::DiscourseImport::ImportTopicUsersTest < ActiveSupport::TestCase
  include DiscourseImportHelpers

  setup do
    create_discourse_schema!
    create :user, :system
    create :user, :ghost
    create :track, slug: "ruby"
    @alice = create :user, handle: "alice"
    @bob = create :user, handle: "bob"
    link_discourse_user!(1, @alice)
    link_discourse_user!(2, @bob)

    insert_discourse_category!(5, "programming")
    insert_discourse_category!(10, "ruby", parent_category_id: 5)
    insert_discourse_category!(7, "staff")

    # Posts 1 and 2, and then a small action, which isn't imported, as post 3.
    insert_discourse_topic!(id: 1, user_id: 1, views: 7)
    insert_discourse!(:posts, id: 102, topic_id: 1, post_number: 2, user_id: 2, raw: "Use each.")
    insert_discourse!(:posts, id: 103, topic_id: 1, post_number: 3, user_id: -1, raw: "", post_type: 3,
      action_code: "closed.enabled")
  end

  test "imports reading positions, cut back to the thread's last_post_number" do
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, last_read_post_number: 3, notification_level: 2)
    insert_discourse!(:topic_users, user_id: 2, topic_id: 1, last_read_post_number: 1, notification_level: 2)

    stats = run!

    assert_equal 3, reading(@alice).last_read_post_number
    assert_equal 1, reading(@bob).last_read_post_number
    assert_equal 2, stats[:readings_imported]
    assert_equal 7, Forum::Thread.find(1).views_count
    assert_empty unread(@alice)
    assert_equal [1], unread(@bob).map(&:id)
  end

  test "keeps a reading at the end of the topic on Discourse read for moderators and members" do
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, last_read_post_number: 3)
    insert_discourse!(:topic_users, user_id: 2, topic_id: 1, last_read_post_number: 9)
    run!

    thread = Forum::Thread.find(1)
    assert_equal [3, 2], [thread.last_post_number, thread.last_visible_post_number]
    assert_equal [3, 3], [reading(@alice), reading(@bob)].map(&:last_read_post_number)
    assert_operator reading(@alice).last_read_post_number, :>=, thread.last_post_number
    assert_operator reading(@alice).last_read_post_number, :>=, thread.last_visible_post_number
  end

  test "shows a post written after the import as unread to someone who read to the end on Discourse" do
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, last_read_post_number: 3, notification_level: 2)
    run!

    thread = Forum::Thread.find(1)
    create :forum_post, thread:, user: @bob, number: thread.last_post_number + 1

    assert_equal [1], unread(@alice).map(&:id)
  end

  test "keeps recent threads read on Discourse out of the New list" do
    insert_discourse_topic!(id: 2, user_id: 2, title: "A recent topic", created_at: 2.days.ago, updated_at: 2.days.ago)
    insert_discourse_topic!(id: 3, user_id: 2, title: "Another recent topic", created_at: 2.days.ago, updated_at: 2.days.ago)
    insert_discourse!(:topic_users, user_id: 1, topic_id: 2, last_read_post_number: 1)

    run!

    assert_equal [3], Forum::Thread::Filter.(user: @alice, filter: "new").map(&:id)
  end

  test "never moves a reading backwards" do
    insert_discourse!(:posts, id: 104, topic_id: 1, post_number: 4, user_id: 2, raw: "And map.")
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, last_read_post_number: 2)
    insert_discourse!(:topic_users, user_id: 2, topic_id: 1, last_read_post_number: 4)
    run!
    Forum::ThreadReading.find_by(user: @alice).update!(last_read_post_number: 4)
    Forum::ThreadReading.find_by(user: @bob).update!(last_read_post_number: 1)

    run!

    assert_equal 4, reading(@alice).last_read_post_number
    assert_equal 4, reading(@bob).last_read_post_number
    assert_equal 2, Forum::ThreadReading.count
  end

  test "turns watching and tracking into a watch and muted into a mute" do
    carol = create :user
    dave = create :user
    link_discourse_user!(3, carol)
    link_discourse_user!(4, dave)
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, notification_level: 3)
    insert_discourse!(:topic_users, user_id: 2, topic_id: 1, notification_level: 0)
    insert_discourse!(:topic_users, user_id: 3, topic_id: 1, notification_level: 2, last_read_post_number: 2)
    insert_discourse!(:topic_users, user_id: 4, topic_id: 1, notification_level: 1, last_read_post_number: 2)

    stats = run!

    assert Forum::ThreadWatch.find_by(user: @alice).watching?
    refute Forum::ThreadWatch.find_by(user: @bob).watching?
    assert Forum::ThreadWatch.find_by(user: carol).watching?
    assert_nil Forum::ThreadWatch.find_by(user: dave)
    assert_equal 3, stats[:watches_imported]
    assert_equal 2, stats[:readings_imported]
    assert_equal 2, Forum::Thread.find(1).watchers_count
  end

  test "only adds the missing watches when asked, leaving readings, watches and mutes alone" do
    carol = create :user
    link_discourse_user!(3, carol)
    insert_discourse_topic!(id: 2, user_id: 1, title: "Another topic")
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, notification_level: 2, last_read_post_number: 2)
    insert_discourse!(:topic_users, user_id: 1, topic_id: 2, notification_level: 3, notifications_changed_at: 1.day.ago)
    insert_discourse!(:topic_users, user_id: 2, topic_id: 1, notification_level: 3, notifications_changed_at: 1.day.ago)
    insert_discourse!(:topic_users, user_id: 3, topic_id: 1, notification_level: 0)
    run!
    # As the import brought them across before tracking became a watch.
    Forum::ThreadWatch.where(user: @alice, thread_id: 1).delete_all
    Forum::ThreadReading.where(user: @alice).delete_all
    Forum::ThreadWatch.find_by(user: @alice, thread_id: 2).update!(watching: false, updated_at: 1.week.ago)
    Forum::ThreadWatch.find_by(user: @bob).update!(watching: false, updated_at: 1.week.ago)
    Forum::Thread::UpdateWatchersCount.([1, 2])

    2.times do
      Forum::DiscourseImport::ImportTopicUsers.(discourse_source, Forum::DiscourseImport::UserMap.new(discourse_source),
        missing_watches_only: true)
    end

    assert Forum::ThreadWatch.find_by(user: @alice, thread_id: 1).watching?
    refute Forum::ThreadWatch.find_by(user: @alice, thread_id: 2).watching?
    refute Forum::ThreadWatch.find_by(user: @bob).watching?
    refute Forum::ThreadWatch.find_by(user: carol).watching?
    assert_equal 0, Forum::ThreadReading.where(user: @alice).count
    assert_equal 1, Forum::Thread.find(1).watchers_count
    assert_equal 0, Forum::Thread.find(2).watchers_count
  end

  test "keeps a newer choice made on our forum, and takes a newer one from Discourse" do
    insert_discourse_topic!(id: 2, user_id: 1, title: "Another topic")
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, notification_level: 3, notifications_changed_at: 1.year.ago)
    insert_discourse!(:topic_users, user_id: 1, topic_id: 2, notification_level: 0, notifications_changed_at: 1.day.ago)
    run!
    Forum::ThreadWatch.find_by(user: @alice, thread_id: 1).update!(watching: false)
    Forum::ThreadWatch.find_by(user: @alice, thread_id: 2).update!(watching: true, updated_at: 1.week.ago)

    run!

    refute Forum::ThreadWatch.find_by(user: @alice, thread_id: 1).watching?
    refute Forum::ThreadWatch.find_by(user: @alice, thread_id: 2).watching?
    assert_equal 0, Forum::Thread.find(1).watchers_count
    assert_equal 0, Forum::Thread.find(2).watchers_count
  end

  test "leaves out the ghost user and topics that weren't imported" do
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 7)
    insert_discourse!(:topic_users, user_id: 99, topic_id: 1, last_read_post_number: 2, notification_level: 3)
    insert_discourse!(:topic_users, user_id: -1, topic_id: 1, last_read_post_number: 2, notification_level: 3)
    insert_discourse!(:topic_users, user_id: 1, topic_id: 2, last_read_post_number: 1, notification_level: 3)

    run!

    assert_equal 0, Forum::ThreadReading.count
    assert_equal 0, Forum::ThreadWatch.count
  end

  private
  def run! = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, topic_map_path: DISCOURSE_TOPIC_MAP)

  def reading(user) = Forum::ThreadReading.find_by!(user:, thread_id: 1)

  def unread(user) = Forum::Thread::Filter.(user:, filter: "unread")
end
