require "test_helper"

class Forum::Thread::CreateTest < ActiveSupport::TestCase
  test "creates the thread, its opening post and its watch" do
    user = create :user
    category = create :forum_category
    create :forum_draft, user:, key: "new-thread"

    thread = Forum::Thread::Create.(user, category, "My first thread", "Hello *all*")

    assert_equal "My first thread", thread.title
    assert_equal "my-first-thread", thread.slug
    assert_equal user, thread.last_post_user
    assert_equal 1, thread.posts_count
    assert_equal 1, thread.first_post.number
    assert_equal "<p>Hello <em>all</em></p>\n", thread.first_post.content_html
    assert_equal 1, category.reload.threads_count
    assert Forum::ThreadWatch.find_by(user:, thread:).watching?
    refute Forum::Draft.exists?(user:, key: "new-thread")
    assert_equal 1, Forum::ThreadReading.find_by(user:, thread:).last_read_post_number
  end

  test "sets the track and exercise" do
    exercise = create :practice_exercise
    track = exercise.track

    thread = Forum::Thread::Create.(create(:user), create(:forum_category), "Another thread", "Hello", track:, exercise:)

    assert_equal track, thread.track
    assert_equal exercise, thread.exercise
  end

  test "refuses an exercise from another track" do
    assert_raises ActiveRecord::RecordInvalid do
      Forum::Thread::Create.(create(:user), create(:forum_category), "Another thread", "Hello",
        track: create(:track, :random_slug), exercise: create(:practice_exercise))
    end
  end

  test "only moderators start threads in a moderators-only category" do
    category = create :forum_category, :moderators_only_threads

    assert_raises(Forum::CategoryModeratorsOnlyError) { Forum::Thread::Create.(create(:user), category, "Announcing", "Hello") }
    assert_equal category, Forum::Thread::Create.(create(:user, roles: [:moderator]), category, "Announcing", "Hello").category
  end

  test "a subcategory of a moderators-only category is moderators-only too" do
    category = create :forum_category, parent: create(:forum_category, :moderators_only_threads)

    assert_raises(Forum::CategoryModeratorsOnlyError) { Forum::Thread::Create.(create(:user), category, "Announcing", "Hello") }
  end

  test "creates nothing if the post is invalid" do
    assert_raises ActiveRecord::RecordInvalid do
      Forum::Thread::Create.(create(:user), create(:forum_category), "A valid title", "")
    end

    assert_equal 0, Forum::Thread.count
  end
end
