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

  test "takes back notifications about its posts, and leaves their images for the nightly cleanup" do
    thread = create :forum_thread
    post = create(:forum_post, thread:)
    notification = create :notification
    notification.update_columns(moderated_content_type: "Forum::Post", moderated_content_id: post.id)
    other_notification = create :notification
    image = create :uploaded_image
    UploadedImage::Reference.create!(uploaded_image: image, referencer: post)
    image.update_column(:unreferenced_at, 1.week.ago)

    Forum::Thread::Delete.(thread)

    refute User::Notification.exists?(notification.id)
    assert User::Notification.exists?(other_notification.id)
    refute UploadedImage::Reference.exists?
    assert_in_delta Time.current, image.reload.unreferenced_at, 5
  end

  test "clears the cached links of the reputation earned in it" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    helper = create(:forum_post, thread:).user
    token = User::ReputationToken::Create.(helper, :forum_help, thread:, level: :positive)
    other_token = User::ReputationToken::Create.(helper, :forum_help, thread: create(:forum_thread), level: :positive)
    other_token.rendering_data
    cached = other_token.reload.rendering_data_cache

    perform_enqueued_jobs { Forum::Thread::Delete.(thread) }

    assert_equal({}, token.reload.rendering_data_cache)
    assert_equal cached, other_token.reload.rendering_data_cache
  end

  test "keeps the records of how it was scored for reputation" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    check = Forum::ThreadReputationCheck.create!(thread:, answers: {})

    Forum::Thread::Delete.(thread)

    assert_equal thread.id, check.reload.thread_id
  end

  test "checks the author may delete it under the lock, when asked to" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    loaded = Forum::Thread.find(thread.id)
    assert loaded.deletable_by?(thread.user)
    # A reply that lands after the author loaded the thread, and before the delete.
    create(:forum_post, thread:)

    assert_raises(Forum::ThreadNotDeletableError) { Forum::Thread::Delete.(loaded, actor: thread.user, check_deletable: true) }
    assert Forum::Thread.exists?(thread.id)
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

  test "closes a review item about its title" do
    create :user, :system
    thread = create :forum_thread, title: "A spammy title"
    post = create(:forum_post, thread:, user: thread.user)
    Moderation::CreateReviewItem.(thread, thread.user, jev_flagged, text: thread.title, record: post, replaced_text: "An old title")

    Forum::Thread::Delete.(thread)

    item = ModerationItem.sole
    assert item.state_resolved?
    assert_equal "deleted", item.resolution
  end
end
