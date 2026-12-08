require "test_helper"

class Forum::Thread::UpdateTest < ActiveSupport::TestCase
  test "moves the thread and keeps the categories' counts right" do
    thread = create :forum_thread
    from = thread.category
    to = Forum::Category.find(:programming)

    Forum::Thread::Update.(thread, category: to)

    assert_equal to, thread.reload.category
    assert_equal 0, from.threads_count
    assert_equal 1, to.threads_count
  end

  test "sets the track and exercise" do
    exercise = create :practice_exercise
    thread = create :forum_thread

    Forum::Thread::Update.(thread, track: exercise.track, exercise:)

    assert_equal exercise.track, thread.reload.track
    assert_equal exercise, thread.exercise
  end

  test "changing the track clears the exercise" do
    exercise = create :practice_exercise
    thread = create :forum_thread, track: exercise.track, exercise: exercise
    other = create :track, :random_slug

    Forum::Thread::Update.(thread, track: other)

    assert_equal other, thread.reload.track
    assert_nil thread.exercise
  end

  test "leaves what isn't given alone" do
    exercise = create :practice_exercise
    thread = create :forum_thread, track: exercise.track, exercise: exercise
    category = Forum::Category.find(:programming)

    Forum::Thread::Update.(thread, category:)

    assert_equal exercise, thread.reload.exercise
  end

  test "refuses an exercise from another track" do
    thread = create :forum_thread, track: create(:track, :random_slug)

    assert_raises(ActiveRecord::RecordInvalid) { Forum::Thread::Update.(thread, exercise: create(:practice_exercise)) }
  end

  test "refuses a deleted thread" do
    thread = create :forum_thread, deleted_at: Time.current

    assert_raises(Forum::ThreadDeletedError) { Forum::Thread::Update.(thread, category: Forum::Category.find(:programming)) }
  end

  test "closes and reopens a thread, and keeps the time of a thread that is already closed" do
    thread = create :forum_thread

    Forum::Thread::Update.(thread, closed: true)
    closed_at = thread.reload.closed_at
    assert closed_at

    travel 1.hour do
      Forum::Thread::Update.(thread, closed: true)
      assert_equal closed_at, thread.reload.closed_at
    end

    Forum::Thread::Update.(thread, closed: false)
    assert_nil thread.reload.closed_at
  end

  test "pins and unpins a thread without changing anything else" do
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category:, closed_at: Time.current)

    Forum::Thread::Update.(thread, pinned: true)
    assert thread.reload.pinned?
    assert thread.closed?
    assert_equal category, thread.category

    Forum::Thread::Update.(thread, pinned: false)
    refute thread.reload.pinned?
  end
end
