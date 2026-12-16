require "test_helper"

class Forum::Post::CreateTest < ActiveSupport::TestCase
  test "numbers the post and updates the thread" do
    thread = create :forum_thread, last_posted_at: 1.day.ago
    create(:forum_post, thread:)
    user = create :user
    create :forum_draft, user:, key: "reply-#{thread.id}"

    post = Forum::Post::Create.(thread, user, "A reply")
    perform_enqueued_jobs

    assert_equal 2, post.number
    thread.reload
    assert_equal 2, thread.posts_count
    assert_equal user, thread.last_post_user
    assert_in_delta post.created_at, thread.last_posted_at, 1
    assert_equal 2, Forum::ThreadReading.find_by(user:, thread:).last_read_post_number
    refute Forum::Draft.exists?(user:)
  end

  test "records the post as activity on its thread" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    post = Forum::Post::Create.(thread, create(:user), "A reply")

    thread.reload
    assert_equal post.created_at, thread.agent_pending_since
    assert thread.last_activity_at
  end

  test "renders the post before it locks the thread" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    locked = false
    thread.define_singleton_method(:with_lock) do |&block|
      locked = true
      super(&block)
    ensure
      locked = false
    end
    rendered_while_locked = []
    Markdown::ParseForForum.stubs(:call).with { rendered_while_locked << locked }.returns("<p>A reply</p>\n")

    post = Forum::Post::Create.(thread, create(:user), "A reply")

    assert_equal [false], rendered_while_locked
    assert_equal "<p>A reply</p>\n", post.content_html
  end

  test "works out the thread's people in a job" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    assert_enqueued_with(job: MandateJob, args: [Forum::Thread::UpdatePosters.name, thread]) do
      Forum::Post::Create.(thread, create(:user), "A reply")
    end
  end

  test "makes the reply the thread's last post straight away" do
    thread = create :forum_thread, last_posted_at: 1.day.ago
    create(:forum_post, thread:, user: thread.user)
    user = create :user

    post = Forum::Post::Create.(thread, user, "A reply")

    thread = Forum::Thread.includes(:first_post_status).find(thread.id)
    assert_equal user, thread.last_post_user
    assert_equal post.reload.created_at, thread.last_posted_at
    assert thread.last_post_reply?
  end

  test "watches the thread for the writer, unless they muted it" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    replier = create :user
    muter = create :user
    create :forum_thread_watch, thread:, user: muter, watching: false

    Forum::Post::Create.(thread, replier, "Hello")
    Forum::Post::Create.(thread, muter, "Hello again")

    assert Forum::ThreadWatch.find_by!(user: replier, thread:).watching?
    refute Forum::ThreadWatch.find_by!(user: muter, thread:).watching?
  end

  test "tells people about the post" do
    thread = create :forum_thread

    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "Forum::Post::Notify" }) do
      Forum::Post::Create.(thread, create(:user), "A reply")
    end
  end

  test "fetches the titles of the post's links later" do
    thread = create :forum_thread

    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "LinkTitle::FetchForContent" }) do
      Forum::Post::Create.(thread, create(:user), "See https://example.com")
    end
    LinkTitle::FetchForContent.expects(:defer).never
    Forum::Post::Create.(thread, create(:user), "No links")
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

  test "checks the post it replies to as it is under the thread's lock" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply_to = create(:forum_post, thread:)
    Forum::Post.where(id: reply_to.id).delete_all

    assert_raises(Forum::PostDeletedError) { Forum::Post::Create.(thread, create(:user), "Hi", reply_to_post: reply_to) }

    moved = create(:forum_post, thread:)
    Forum::Post.where(id: moved.id).update_all(thread_id: create(:forum_thread).id)

    assert_raises(Forum::PostNotInThreadError) { Forum::Post::Create.(thread, create(:user), "Hi", reply_to_post: moved) }
  end

  test "rejects a reply to a thread that was locked after it was loaded" do
    thread = create :forum_thread
    Forum::Thread.find(thread.id).update!(locked_at: Time.current)

    assert_raises(Forum::ThreadLockedError) { Forum::Post::Create.(thread, create(:user), "Hi") }
  end

  test "rejects replies to locked threads" do
    thread = create :forum_thread, locked_at: Time.current

    assert_raises(Forum::ThreadLockedError) { Forum::Post::Create.(thread, create(:user), "Hi") }
  end

  test "lets a moderator reply to a locked thread" do
    thread = create :forum_thread, locked_at: Time.current

    post = Forum::Post::Create.(thread, create(:user, roles: [:moderator]), "Hi")

    assert post.persisted?
  end

  test "leaves the gap where a post was deleted" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    Forum::Post::Delete.(create(:forum_post, thread:))
    create(:forum_post, thread:, number: 3)

    post = Forum::Post::Create.(thread.reload, create(:user), "A reply")

    assert_equal 4, post.number
    assert_equal [1, 3, 4], thread.posts.pluck(:number)
  end

  test "rejects a reply to a deleted opening post" do
    thread = create :forum_thread
    deleted = create :forum_post, thread:, number: 1, deleted_at: Time.current

    assert_raises(Forum::PostDeletedError) { Forum::Post::Create.(thread, create(:user), "Hi", reply_to_post: deleted) }
  end

  test "an untrusted author's reply is hidden while Jev checks it" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    post = Forum::Post::Create.(thread, create(:user, roles: []), "A reply")

    assert post.reload.moderation_unchecked_presume_unsafe?
    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "Moderation::CheckContent" })
    assert_equal 1, thread.reload.posts_count
  end

  test "a maturing author's reply shows while Jev checks it" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    post = Forum::Post::Create.(thread, maturing_user, "A reply")

    assert post.reload.moderation_unchecked_presume_safe?
    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "Moderation::CheckContent" })
  end

  test "a trusted author's reply is not checked" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    post = Forum::Post::Create.(thread, create(:user, roles: [:staff]), "A reply")

    assert post.reload.moderation_skipped?
    assert_no_enqueued_jobs(only: MandateJob) { Moderation::Moderate.(post) }
  end

  test "refuses a reply to a post that is pending moderation" do
    thread = create :forum_thread
    flagged = create :forum_post, thread:, moderation_status: :flagged

    assert_raises Forum::PostPendingModerationError do
      Forum::Post::Create.(thread, create(:user), "Quoting you", reply_to_post: flagged)
    end
  end

  test "a new post means the thread is scored for reputation again" do
    thread = create :forum_thread, reputation_awarded: true
    create(:forum_post, thread:)

    Forum::Post::Create.(thread, create(:user), "A reply")

    refute thread.reload.reputation_awarded?
  end
end
