require "test_helper"

class Forum::Thread::RetrieveTest < ActiveSupport::TestCase
  test "lists public threads, latest first" do
    old = create :forum_thread, last_posted_at: 2.days.ago
    recent = create :forum_thread, last_posted_at: 1.hour.ago
    create :forum_thread, category: Forum::Category.find(:building_moderators)

    assert_equal [recent, old], Forum::Thread::Retrieve.().to_a
  end

  test "a category lists its pinned threads first" do
    category = Forum::Category.find(:support)
    recent = create :forum_thread, category:, last_posted_at: 1.hour.ago
    pinned = create :forum_thread, category:, last_posted_at: 2.days.ago, pinned_at: 3.days.ago

    assert_equal [pinned, recent], Forum::Thread::Retrieve.(category:).to_a
  end

  test "a parent category sorts a thread pinned in an area like any other" do
    parent = Forum::Category.find(:support)
    area = parent.subcategories.first
    recent = create :forum_thread, category: area, last_posted_at: 1.hour.ago
    pinned = create :forum_thread, category: area, last_posted_at: 2.days.ago, pinned_at: 3.days.ago

    assert_equal [recent, pinned], Forum::Thread::Retrieve.(category: parent).to_a
    assert_equal [pinned, recent], Forum::Thread::Retrieve.(category: area).to_a
  end

  test "all threads sorts a pinned thread like any other" do
    recent = create :forum_thread, last_posted_at: 1.hour.ago
    pinned = create :forum_thread, last_posted_at: 2.days.ago, pinned_at: 3.days.ago

    assert_equal [recent, pinned], Forum::Thread::Retrieve.().to_a
  end

  test "orders by likes for top" do
    few = create :forum_thread, likes_count: 1
    many = create :forum_thread, likes_count: 9

    assert_equal [many, few], Forum::Thread::Retrieve.(order: "top").to_a
  end

  test "a category includes its subcategories" do
    parent = Forum::Category.find(:support)
    in_parent = create :forum_thread, category: parent, last_posted_at: 1.hour.ago
    in_child = create :forum_thread, category: Forum::Category.find(:support_translation), last_posted_at: 2.hours.ago
    create :forum_thread

    assert_equal [in_parent, in_child], Forum::Thread::Retrieve.(category: parent).to_a
  end

  test "filters by track, and General means no track" do
    ruby = create :track, :random_slug
    on_ruby = create :forum_thread, track: ruby
    general = create :forum_thread
    create :forum_thread, track: create(:track, :random_slug)

    assert_equal [on_ruby], Forum::Thread::Retrieve.(track: ruby).to_a
    assert_equal [general], Forum::Thread::Retrieve.(track: Forum::Thread::Filter::GENERAL).to_a
  end

  test "mine lists the threads that match any of the chosen kinds" do
    user = create :user
    started = create :forum_thread, user:, last_posted_at: 1.hour.ago
    involved = create :forum_thread, last_posted_at: 2.hours.ago
    create :forum_post, thread: involved, user: user
    watched = create :forum_thread, last_posted_at: 3.hours.ago
    create :forum_thread_watch, thread: watched, user: user
    create :forum_thread_watch, thread: create(:forum_thread), user:, watching: false
    create :forum_thread

    assert_equal [started], Forum::Thread::Retrieve.(user:, mine: %w[started]).to_a
    assert_equal [involved], Forum::Thread::Retrieve.(user:, mine: %w[involved]).to_a
    assert_equal [watched], Forum::Thread::Retrieve.(user:, mine: %w[watching]).to_a
    assert_equal [started, involved, watched], Forum::Thread::Retrieve.(user:, mine: %w[started involved watching]).to_a
  end

  test "involved ignores a deleted opening post" do
    user = create :user
    thread = create :forum_thread, user: user
    create :forum_post, thread:, user:, number: 1, deleted_at: Time.current

    assert_empty Forum::Thread::Retrieve.(user:, mine: %w[involved]).to_a
  end

  test "mine and the other filters combine" do
    user = create :user
    track = create :track, :random_slug
    mine_on_track = create :forum_thread, user:, track: track
    create :forum_thread, user: user
    create :forum_thread, track: track

    assert_equal [mine_on_track], Forum::Thread::Retrieve.(user:, mine: %w[started], track:).to_a
  end

  test "mine is ignored for a signed-out visitor and for unknown kinds" do
    thread = create :forum_thread

    assert_equal [thread], Forum::Thread::Retrieve.(mine: %w[started]).to_a
    assert_equal [thread], Forum::Thread::Retrieve.(user: create(:user), mine: %w[nonsense]).to_a
  end

  test "unread lists read threads with newer posts" do
    user = create :user
    unread = create :forum_thread
    3.times { create :forum_post, thread: unread }
    read = create :forum_thread
    2.times { create :forum_post, thread: read }
    create :forum_thread
    create :forum_thread_reading, :watched, user:, thread: unread, last_read_post_number: 1
    create :forum_thread_reading, :watched, user:, thread: read, last_read_post_number: 2

    assert_equal [unread], Forum::Thread::Retrieve.(user:, filter: "unread").to_a
  end

  test "new lists recent threads the user has not opened" do
    user = create :user
    fresh = create :forum_thread
    opened = create :forum_thread
    create :forum_thread, created_at: 15.days.ago
    create :forum_thread_reading, user:, thread: opened

    assert_equal [fresh], Forum::Thread::Retrieve.(user:, filter: "new").to_a
  end

  test "threads in the Moderators category are listed for moderators only" do
    staff_thread = create :forum_thread, category: Forum::Category.find(:building_moderators)

    assert_empty Forum::Thread::Retrieve.(user: create(:user), filter: "new").to_a
    assert_empty Forum::Thread::Retrieve.().to_a
    assert_equal [staff_thread], Forum::Thread::Retrieve.(user: create(:user, roles: [:moderator]), filter: "new").to_a
    assert_equal [staff_thread], Forum::Thread::Retrieve.(user: create(:user, roles: [:moderator])).to_a
  end

  test "unread skips the replies the reader can't see" do
    user = create :user
    thread = create :forum_thread
    create(:forum_post, thread:)
    create :forum_post, thread:, moderation_status: :author_disabled
    create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    create :forum_thread_reading, :watched, user:, thread:, last_read_post_number: 1

    assert_empty Forum::Thread::Retrieve.(user:, filter: "unread").to_a
  end

  test "a disabled author's reply doesn't leave a thread unread for moderators" do
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread
    create(:forum_post, thread:)
    create :forum_post, thread:, moderation_status: :author_disabled
    create :forum_thread_reading, :watched, user: moderator, thread:, last_read_post_number: 1

    assert_empty Forum::Thread::Retrieve.(user: moderator, filter: "unread").to_a
  end

  test "unread skips the posts that were deleted" do
    user = create :user
    only_deleted_after = create :forum_thread
    2.times { create :forum_post, thread: only_deleted_after }
    Forum::Post::Delete.(create(:forum_post, thread: only_deleted_after))
    create :forum_thread_reading, :watched, user:, thread: only_deleted_after, last_read_post_number: 2

    assert_empty Forum::Thread::Retrieve.(user:, filter: "unread").to_a
  end

  test "includes the Moderators category for moderators" do
    category = Forum::Category.find(:building_moderators)
    thread = create :forum_thread, category: category
    moderator = create :user, roles: [:moderator]

    assert_equal [thread], Forum::Thread::Retrieve.(category:, user: moderator).to_a
    assert_empty Forum::Thread::Retrieve.(category:, user: create(:user)).to_a
  end

  test "includes the Maintainer admins category for maintainer admins only" do
    category = Forum::Category.find(:building_maintainer_admins)
    thread = create :forum_thread, category: category

    assert_equal [thread], Forum::Thread::Retrieve.(category:, user: create(:user, roles: [:maintainer_admin])).to_a
    assert_empty Forum::Thread::Retrieve.(category:, user: create(:user, roles: [:moderator])).to_a
    assert_empty Forum::Thread::Retrieve.(category:, user: create(:user, roles: [:maintainer])).to_a
  end

  test "includes the bootcamp category for its members and moderators, in every list" do
    category = Forum::Category.find(:bootcamp)
    thread = create :forum_thread, category: category
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)
    moderator = create :user, roles: [:moderator]

    [attendee, moderator].each do |user|
      assert_equal [thread], Forum::Thread::Retrieve.(category:, user:).to_a
      assert_equal [thread], Forum::Thread::Retrieve.(user:).to_a
      assert_equal [thread], Forum::Thread::Retrieve.(user:, filter: "new").to_a
    end
    [create(:user), nil].each do |user|
      assert_empty Forum::Thread::Retrieve.(category:, user:).to_a
      assert_empty Forum::Thread::Retrieve.(user:).to_a
    end
  end

  test "paginates" do
    3.times { create :forum_thread }

    threads = Forum::Thread::Retrieve.(page: 2, per: 2)
    assert_equal 1, threads.size
    assert_equal 3, threads.total_count
  end
end
