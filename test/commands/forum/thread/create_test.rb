require "test_helper"

class Forum::Thread::CreateTest < ActiveSupport::TestCase
  test "creates the thread and its opening post, and watches it" do
    user = create :user, roles: [:staff]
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
    assert Forum::ThreadWatch.find_by!(user:, thread:).watching?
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

  test "an untrusted author's thread is hidden from others while Jev checks it with its title" do
    author = create :user, roles: []

    thread = Forum::Thread::Create.(author, Forum::Category.find(:off_topic), "Help with loops", "How do loops work?")

    assert thread.first_post.moderation_unchecked_presume_unsafe?
    assert_equal :forum_thread, thread.first_post.moderation_type
    assert_equal "Help with loops", thread.first_post.moderation_thread_title
    refute thread.visible_to?(create(:user))
    assert thread.visible_to?(author)
    assert_empty Forum::Thread.listed_for(create(:user))
    assert_equal [thread], Forum::Thread.listed_for(author).to_a
  end

  test "a trusted author's thread is listed at once" do
    thread = Forum::Thread::Create.(create(:user, roles: [:staff]), Forum::Category.find(:off_topic), "Help with loops", "Loops")

    assert thread.first_post.moderation_skipped?
    assert_equal [thread], Forum::Thread.listed_for(nil).to_a
  end
end
