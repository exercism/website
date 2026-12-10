require "test_helper"

class Forum::Thread::DeleteTest < ActiveSupport::TestCase
  test "removes the thread, its posts and everything that depends on them" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:, reply_to_post: first)
    answer = create(:forum_post, thread:, reply_to_post: reply)
    thread.update!(resolution_post: answer, resolution_marked_by: thread.user)
    Forum::Post::Like.(reply, create(:user))
    Forum::Post::Update.(reply, reply.user, "Edited")
    create(:forum_thread_reading, thread:)
    create(:forum_thread_watch, thread:)
    draft = create(:forum_draft, key: Forum::Draft.reply_key(thread))
    other_draft = create(:forum_draft)
    category = thread.category

    Forum::Thread::Delete.(thread)

    refute Forum::Thread.exists?(thread.id)
    refute Forum::Post.where(id: [first.id, reply.id, answer.id]).exists?
    refute Forum::Like.exists?
    refute Forum::PostRevision.exists?
    refute Forum::ThreadReading.exists?
    refute Forum::ThreadWatch.exists?
    refute Forum::Draft.exists?(draft.id)
    assert Forum::Draft.exists?(other_draft.id)
    assert_equal 0, category.threads_count
  end

  test "keeps posts in other threads that replied to its posts, without the link" do
    thread = create :forum_thread
    first = create(:forum_post, thread:)
    other = create(:forum_post, reply_to_post: first)

    Forum::Thread::Delete.(thread)

    assert_nil other.reload.reply_to_post
  end

  test "keeps the review items about its posts, closed" do
    create :user, :system
    thread = create :forum_thread
    post = create(:forum_post, thread:, content_markdown: "Spam spam spam")
    Moderation::CreateReviewItem.(post, post.user, Moderation::Report.new(reporter: create(:user), reason: "Rude"), record: post)

    Forum::Thread::Delete.(thread)

    item = ModerationItem.sole
    assert item.state_resolved?
    assert_equal "deleted", item.resolution
    assert_equal "Spam spam spam", item.content_snapshot
  end
end
