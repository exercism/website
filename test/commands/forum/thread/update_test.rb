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
    thread = create :forum_thread, category: Forum::Category.find(:programming)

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

  test "keeps the track and exercise of a thread moved to a category without a track filter, and sets them there" do
    exercise = create :practice_exercise
    thread = create :forum_thread, track: exercise.track, exercise: exercise

    Forum::Thread::Update.(thread, category: Forum::Category.find(:off_topic))

    assert_equal exercise.track, thread.reload.track
    assert_equal exercise, thread.exercise

    other = create :practice_exercise, track: create(:track, :random_slug)
    Forum::Thread::Update.(thread, track: other.track, exercise: other)

    assert_equal other.track, thread.reload.track
    assert_equal other, thread.exercise
  end

  test "refuses an exercise from another track" do
    thread = create :forum_thread, track: create(:track, :random_slug)

    assert_raises(ActiveRecord::RecordInvalid) { Forum::Thread::Update.(thread, exercise: create(:practice_exercise)) }
  end

  test "locks and unlocks a thread, and keeps the time of a thread that is already locked" do
    thread = create :forum_thread

    Forum::Thread::Update.(thread, locked: true)
    locked_at = thread.reload.locked_at
    assert locked_at

    travel 1.hour do
      Forum::Thread::Update.(thread, locked: true)
      assert_equal locked_at, thread.reload.locked_at
    end

    Forum::Thread::Update.(thread, locked: false)
    assert_nil thread.reload.locked_at
  end

  test "pins and unpins a thread without changing anything else" do
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category:, locked_at: Time.current)

    Forum::Thread::Update.(thread, pinned: true)
    assert thread.reload.pinned?
    assert thread.locked?
    assert_equal category, thread.category

    Forum::Thread::Update.(thread, pinned: false)
    refute thread.reload.pinned?
  end
end
