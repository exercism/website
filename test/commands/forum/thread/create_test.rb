require "test_helper"

class Forum::Thread::CreateTest < ActiveSupport::TestCase
  test "creates the thread, and its opening post, and doesn't watch it" do
    user = create :user
    category = Forum::Category.find(:programming)
    create :forum_draft, user:, key: "new-thread"

    thread = Forum::Thread::Create.(user, category, "My first thread", "Hello *all*")

    assert_equal "My first thread", thread.title
    assert_equal "my-first-thread", thread.slug
    assert_equal user, thread.last_post_user
    assert_equal 1, thread.posts_count
    assert_equal 1, thread.first_post.number
    assert_equal "<p>Hello <em>all</em></p>\n", thread.first_post.content_html
    assert_equal 1, category.threads_count
    refute Forum::ThreadWatch.exists?(user:, thread:)
    refute Forum::Draft.exists?(user:, key: "new-thread")
    assert_equal 1, Forum::ThreadReading.find_by(user:, thread:).last_read_post_number
  end

  test "sets the track and exercise" do
    exercise = create :practice_exercise
    track = exercise.track

    thread = Forum::Thread::Create.(create(:user), Forum::Category.find(:programming), "Another thread", "Hello", track:, exercise:)

    assert_equal track, thread.track
    assert_equal exercise, thread.exercise
  end

  test "refuses an exercise from another track" do
    assert_raises ActiveRecord::RecordInvalid do
      Forum::Thread::Create.(create(:user), Forum::Category.find(:programming), "Another thread", "Hello",
        track: create(:track, :random_slug), exercise: create(:practice_exercise))
    end
  end

  test "only moderators start threads in a moderators-only category" do
    category = Forum::Category.find(:announcements)

    assert_raises(Forum::CategoryModeratorsOnlyError) { Forum::Thread::Create.(create(:user), category, "Announcing", "Hello") }
    assert_equal category, Forum::Thread::Create.(create(:user, roles: [:moderator]), category, "Announcing", "Hello").category
  end

  test "creates nothing if the post is invalid" do
    assert_raises ActiveRecord::RecordInvalid do
      Forum::Thread::Create.(create(:user), Forum::Category.find(:programming), "A valid title", "")
    end

    assert_equal 0, Forum::Thread.count
  end
end
