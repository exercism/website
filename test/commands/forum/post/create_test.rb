require "test_helper"

class Forum::Post::CreateTest < ActiveSupport::TestCase
  test "numbers the post and updates the thread" do
    thread = create :forum_thread, last_posted_at: 1.day.ago
    create(:forum_post, thread:)
    user = create :user
    create :forum_draft, user:, key: "reply-#{thread.id}"

    post = Forum::Post::Create.(thread, user, "A reply")

    assert_equal 2, post.number
    thread.reload
    assert_equal 2, thread.posts_count
    assert_equal user, thread.last_post_user
    assert_in_delta post.created_at, thread.last_posted_at, 1
    assert_equal 2, Forum::ThreadReading.find_by(user:, thread:).last_read_post_number
    refute Forum::Draft.exists?(user:)
  end

  test "records the post it replies to" do
    thread = create :forum_thread
    first = create(:forum_post, thread:)

    post = Forum::Post::Create.(thread, create(:user), "Quoting you", reply_to_post: first)

    assert_equal first, post.reply_to_post
  end

  test "rejects a reply to another thread's post" do
    assert_raises Forum::PostNotInThreadError do
      Forum::Post::Create.(create(:forum_thread), create(:user), "Hi", reply_to_post: create(:forum_post))
    end
  end

  test "rejects replies to closed threads" do
    thread = create :forum_thread, closed_at: Time.current

    assert_raises(Forum::ThreadClosedError) { Forum::Post::Create.(thread, create(:user), "Hi") }
  end
end
