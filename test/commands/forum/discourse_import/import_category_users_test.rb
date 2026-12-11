require "test_helper"

class Forum::DiscourseImport::ImportCategoryUsersTest < ActiveSupport::TestCase
  include DiscourseImportHelpers

  setup do
    create_discourse_schema!
    create :user, :system
    create :user, :ghost
    @ruby = create :track, slug: "ruby"
    create :practice_exercise, track: @ruby, slug: "two-fer"
    @alice = create :user, handle: "alice"
    @bob = create :user, handle: "bob"
    link_discourse_user!(1, @alice)
    link_discourse_user!(2, @bob)

    insert_discourse_category!(4, "exercism")
    insert_discourse_category!(20, "announcements", parent_category_id: 4)
    insert_discourse_category!(21, "site-updates", parent_category_id: 4)
    insert_discourse_category!(22, "mentoring-chat", parent_category_id: 4)
    insert_discourse_category!(5, "programming")
    insert_discourse_category!(10, "ruby", parent_category_id: 5)
    insert_discourse_category!(7, "staff")
    insert_discourse_category!(661, "bootcamp")
  end

  test "imports category watches into the categories the topics went to" do
    insert_discourse!(:category_users, user_id: 1, category_id: 20, notification_level: 3)
    insert_discourse!(:category_users, user_id: 1, category_id: 21, notification_level: 3)
    insert_discourse!(:category_users, user_id: 2, category_id: 661, notification_level: 3)
    insert_discourse!(:category_users, user_id: 2, category_id: 20, notification_level: 2)

    stats = run!

    assert_equal [[@alice.id, "announcements"], [@bob.id, "bootcamp"]].sort,
      Forum::CategoryWatch.pluck(:user_id, :category).map { |user_id, category| [user_id, category.key] }.sort
    assert_equal 2, stats[:category_watches_imported]
  end

  test "leaves out watches on broad, track, private and unknown categories, and by the ghost user" do
    insert_discourse!(:category_users, user_id: 1, category_id: 22, notification_level: 3)
    insert_discourse!(:category_users, user_id: 1, category_id: 10, notification_level: 3)
    insert_discourse!(:category_users, user_id: 1, category_id: 7, notification_level: 3)
    insert_discourse!(:category_users, user_id: 1, category_id: 999, notification_level: 3)
    insert_discourse!(:category_users, user_id: 99, category_id: 20, notification_level: 3)

    stats = run!

    assert_equal 0, Forum::CategoryWatch.count
    assert_equal 5, stats[:category_watches_left_out]
  end

  test "imports watching first post as a category watch" do
    insert_discourse!(:category_users, user_id: 1, category_id: 20, notification_level: 4)
    insert_discourse!(:category_users, user_id: 2, category_id: 661, notification_level: 4)

    stats = run!

    assert_equal [[@alice.id, "announcements"], [@bob.id, "bootcamp"]].sort,
      Forum::CategoryWatch.pluck(:user_id, :category).map { |user_id, category| [user_id, category.key] }.sort
    assert_equal 2, stats[:category_watches_imported]
  end

  test "counts the mutes, which have no place here" do
    insert_discourse!(:category_users, user_id: 1, category_id: 20, notification_level: 0)
    insert_discourse!(:category_users, user_id: 2, category_id: 20, notification_level: 0)

    stats = run!

    assert_equal 0, Forum::CategoryWatch.count
    assert_equal 2, stats[:category_mutes_left_out]
  end

  test "can run again, and keeps the watches people already have" do
    insert_discourse!(:category_users, user_id: 1, category_id: 20, notification_level: 3)
    run!

    stats = run!

    assert_equal 1, Forum::CategoryWatch.count
    assert_equal 0, stats[:category_watches_imported]
  end

  test "counts tag watches and mutes by what the tags would become" do
    insert_discourse!(:tags, id: 1, name: "ruby")
    insert_discourse!(:tags, id: 2, name: "two-fer")
    insert_discourse!(:tags, id: 3, name: "meta")
    insert_discourse!(:tag_users, user_id: 1, tag_id: 1, notification_level: 3)
    insert_discourse!(:tag_users, user_id: 2, tag_id: 1, notification_level: 3)
    insert_discourse!(:tag_users, user_id: 1, tag_id: 2, notification_level: 4)
    insert_discourse!(:tag_users, user_id: 1, tag_id: 3, notification_level: 0)

    tags = run![:tag_users]

    assert_equal({ tracks: 2, exercises: 0, other: 0 }, tags[:watching])
    assert_equal({ tracks: 0, exercises: 1, other: 0 }, tags[:watching_first_post])
    assert_equal({ tracks: 0, exercises: 0, other: 1 }, tags[:muted])
    assert_includes tags[:tags], { name: "ruby", level: :watching, count: 2, becomes: :track }
  end

  private
  def run! = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, topic_map_path: DISCOURSE_TOPIC_MAP)
end
