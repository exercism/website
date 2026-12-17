require "test_helper"

class Forum::Thread::FilterTest < ActiveSupport::TestCase
  setup do
    @support = Forum::Category.find(:support)
    @area = Forum::Category.find(:support_translation)
  end

  test "lists a category's threads with its subcategories' threads" do
    in_support = thread_in(@support)
    in_area = thread_in(@area)
    thread_in(Forum::Category.find(:off_topic))

    assert_threads([in_support, in_area], category: @support)
    assert_threads([in_area], category: @area)
  end

  test "leaves out the categories the user can't see" do
    everyone = thread_in(@support)
    moderators = thread_in(Forum::Category.find(:building_moderators))

    assert_threads([everyone], user: nil)
    assert_threads([everyone, moderators], user: create(:user, roles: [:moderator]))
  end

  test "filters by track, by no track, and by exercise" do
    exercise = create :practice_exercise
    track = exercise.track
    programming = Forum::Category.find(:programming)
    about_exercise = thread_in(programming, track:, exercise:)
    about_track = thread_in(programming, track:)
    general = thread_in(programming)

    assert_threads([about_exercise, about_track], track:)
    assert_threads([general], track: Forum::Thread::Filter::GENERAL)
    assert_threads([about_exercise], track:, exercise:)
  end

  test "filters by language" do
    pt_br = thread_in(@area, locale: "pt-BR")
    thread_in(@area, locale: "de")
    thread_in(@area)

    assert_threads([pt_br], category: @area, locale: "pt-BR")
  end

  test "lists the threads a user started, posted in or watches, combining the choices" do
    user = create :user
    started = thread_in(@support, user:)
    involved = thread_in(@support)
    create(:forum_post, thread: involved, user:)
    watched = thread_in(@support)
    create(:forum_thread_watch, thread: watched, user:)
    thread_in(@support)

    assert_threads([started], user:, mine: %w[started])
    assert_threads([started, involved], user:, mine: %w[involved])
    assert_threads([watched], user:, mine: %w[watching])
    assert_threads([started, watched], user:, mine: %w[started watching nonsense])
  end

  test "ignores the mine and personal filters without a user" do
    thread = thread_in(@support)

    assert_threads([thread], mine: %w[started], filter: "unread")
  end

  test "filters by status" do
    solved = thread_in(@support)
    solved.update!(resolution_post: create(:forum_post, thread: solved, number: 2))
    unsolved = thread_in(@support)

    assert_threads([solved], status: "resolved")
    assert_threads([unsolved], status: "unresolved")
    assert_threads([solved], status: "solved")
    assert_threads([unsolved], status: "unsolved")
    assert_threads([solved, unsolved], status: "nonsense")
  end

  test "lists the threads the user watches with posts after their last read one" do
    user = create :user
    unread = thread_in(@support)
    create(:forum_post, thread: unread, number: 2)
    create(:forum_thread_reading, :watched, thread: unread, user:)
    read = thread_in(@support)
    create(:forum_thread_reading, :watched, thread: read, user:)
    thread_in(@support)

    assert_threads([unread], user:, filter: "unread")
  end

  test "leaves out the threads the user has read but doesn't watch or has muted" do
    user = create :user
    unwatched = thread_in(@support)
    muted = thread_in(@support)
    [unwatched, muted].each do |thread|
      create(:forum_post, thread:, number: 2)
      create(:forum_thread_reading, thread:, user:, last_read_post_number: 1)
    end
    create(:forum_thread_watch, thread: muted, user:, watching: false)

    assert_threads([], user:, filter: "unread")
  end

  test "leaves a thread with only a reply waiting for Jev out of a member's unread list, and keeps it in a moderator's" do
    member = create :user
    moderator = create :user, roles: [:moderator]
    thread = thread_in(@support)
    create(:forum_post, thread:, number: 2, moderation_status: :unchecked_presume_unsafe)
    [member, moderator].each { |user| create(:forum_thread_reading, :watched, thread:, user:) }

    assert_threads([], user: member, filter: "unread")
    assert_threads([thread], user: moderator, filter: "unread")
  end

  test "leaves a thread out of a moderator's unread list when its last number belongs to no post" do
    moderator = create :user, roles: [:moderator]
    deleted = thread_in(@support)
    create(:forum_post, thread: deleted, number: 2, deleted_at: Time.current)
    # As for a Discourse topic that ended with a small action, which isn't imported.
    small_action = thread_in(@support)
    small_action.update_columns(last_post_number: 2)
    [deleted, small_action].each { |thread| create(:forum_thread_reading, :watched, thread:, user: moderator) }

    assert_threads([], user: moderator, filter: "unread")
  end

  test "lists recent threads the user hasn't opened as new" do
    user = create :user
    fresh = thread_in(@support)
    opened = thread_in(@support)
    create(:forum_thread_reading, thread: opened, user:)
    thread_in(@support, created_at: (Forum::NEW_THREAD_PERIOD + 1.day).ago)

    assert_threads([fresh], user:, filter: "new")
  end

  test "watched lists the threads the user watches and the threads in the lists they watch, apart from muted ones" do
    user = create :user
    watched = thread_in(Forum::Category.find(:off_topic))
    create(:forum_thread_watch, thread: watched, user:)
    in_area = thread_in(@area)
    muted = thread_in(@area)
    create(:forum_thread_watch, thread: muted, user:, watching: false)
    create(:forum_category_watch, user:, category: @support)
    programming = Forum::Category.find(:programming)
    general = thread_in(programming)
    thread_in(programming, track: create(:track))
    create(:forum_category_watch, user:, category: programming, general: true)
    thread_in(Forum::Category.find(:off_topic))

    assert_threads([watched, in_area, general], user:, watched: true)
    assert_threads([], user: create(:user), watched: true)
  end

  private
  def thread_in(category, **attributes)
    create(:forum_thread, category:, **attributes).tap do |thread|
      create(:forum_post, thread:, user: thread.user, number: 1)
    end
  end

  def assert_threads(expected, **filters)
    assert_equal_arrays expected.map(&:id), Forum::Thread::Filter.(**filters).pluck(:id), filters.inspect
  end
end
