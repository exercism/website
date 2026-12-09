require "test_helper"

class Forum::Thread::MovePostsTest < ActiveSupport::TestCase
  setup do
    @source = create :forum_thread
    @opening = create :forum_post, thread: @source, user: @source.user, created_at: 5.days.ago
    @first = create :forum_post, thread: @source, created_at: 4.days.ago
    @kept = create :forum_post, thread: @source, created_at: 3.days.ago
    @second = create :forum_post, thread: @source, created_at: 2.days.ago
    @last = create :forum_post, thread: @source, created_at: 1.day.ago
    Forum::Thread::UpdateCounts.(@source)
  end

  test "moves posts to a new thread, which the first of them starts" do
    destination = Forum::Thread.new(title: "A thread of its own", category: Forum::Category.find(:programming))

    moved = Forum::Thread::MovePosts.([@second.id, @first.id], @source, destination)

    assert moved.persisted?
    assert_equal ["A thread of its own", :programming, @first.user], [moved.title, moved.category.key.to_sym, moved.user]
    assert_equal @first.created_at.to_i, moved.created_at.to_i
    assert_equal [[@first.id, 1], [@second.id, 2]], moved.posts.pluck(:id, :number)
    assert_equal [2, @second.user, @second.created_at.to_i], [moved.posts_count, moved.last_post_user, moved.last_posted_at.to_i]
  end

  test "moves posts to the end of an existing thread, and the rest keep their numbers" do
    destination = create :forum_thread
    create :forum_post, thread: destination, created_at: 1.hour.ago
    create :forum_post, thread: destination, created_at: 1.minute.ago, deleted_at: Time.current

    Forum::Thread::MovePosts.([@first.id, @second.id], @source, destination)

    assert_equal [1, 2, 3, 4], destination.posts.pluck(:number)
    assert_equal [@first.id, @second.id], destination.posts.where(number: [3, 4]).pluck(:id)
    assert_equal [[@opening.id, 1], [@kept.id, 3], [@last.id, 5]], @source.posts.pluck(:id, :number)
  end

  test "works out both threads' counts and last posters" do
    destination = create :forum_thread
    create :forum_post, thread: destination, created_at: 3.hours.ago
    Forum::Post::Like.(@last, create(:user))
    Forum::Post::Like.(@last, create(:user))
    Forum::Post::Like.(@kept, create(:user))

    Forum::Thread::MovePosts.([@last.id], @source, destination)
    perform_enqueued_jobs

    @source.reload
    destination.reload
    assert_equal [4, 1, @second.user], [@source.posts_count, @source.likes_count, @source.last_post_user]
    assert_equal [2, 2, @last.user], [destination.posts_count, destination.likes_count, destination.last_post_user]
  end

  test "posts keep their likes and edit history" do
    liker = create :user
    Forum::Post::Like.(@first, liker)
    Forum::Post::Update.(@first, @first.user, "Edited")
    # The edit goes to Jev, who passes it.
    @first.update_column(:moderation_status, Forum::Post.moderation_statuses[:skipped])
    destination = create :forum_thread
    create(:forum_post, thread: destination)

    Forum::Thread::MovePosts.([@first.id], @source, destination)

    @first.reload
    assert_equal destination, @first.thread
    assert_equal [1, [liker.id]], [@first.likes_count, Forum::Like.where(post: @first).pluck(:user_id)]
    assert_equal ["Here is my question."], @first.revisions.pluck(:content_markdown)
  end

  test "clears the source's answer when the answer moves" do
    Forum::Thread::MarkResolution.(@source, @second, @source.user)
    destination = Forum::Thread.new(title: "A thread of its own", category: @source.category)

    Forum::Thread::MovePosts.([@second.id], @source, destination)

    refute @source.reload.resolved?
  end

  test "keeps the source's answer when it stays" do
    Forum::Thread::MarkResolution.(@source, @kept, @source.user)
    destination = Forum::Thread.new(title: "A thread of its own", category: @source.category)

    Forum::Thread::MovePosts.([@second.id], @source, destination)

    assert_equal @kept, @source.reload.resolution_post
  end

  test "refuses the opening post" do
    destination = create :forum_thread

    assert_raises(Forum::OpeningPostNotMovableError) do
      Forum::Thread::MovePosts.([@opening.id, @first.id], @source, destination)
    end
    assert_equal @source, @first.reload.thread
  end

  test "refuses posts from another thread, and no posts at all" do
    destination = create :forum_thread
    other = create :forum_post

    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MovePosts.([@first.id, other.id], @source, destination) }
    assert_raises(Forum::PostNotInThreadError) { Forum::Thread::MovePosts.([], @source, destination) }
  end

  test "refuses deleted posts and posts being checked" do
    destination = create :forum_thread
    @first.update!(deleted_at: Time.current)
    @second.update!(moderation_status: :flagged)

    assert_raises(Forum::PostDeletedError) { Forum::Thread::MovePosts.([@first.id], @source, destination) }
    assert_raises(Forum::PostPendingModerationError) { Forum::Thread::MovePosts.([@second.id], @source, destination) }
  end

  test "refuses the same thread and a deleted destination" do
    assert_raises(Forum::MoveToSameThreadError) { Forum::Thread::MovePosts.([@first.id], @source, @source) }

    deleted = create :forum_thread, deleted_at: Time.current
    assert_raises(Forum::ThreadDeletedError) { Forum::Thread::MovePosts.([@first.id], @source, deleted) }
  end

  test "a new thread with no title is not created, and nothing moves" do
    destination = Forum::Thread.new(title: "", category: @source.category)

    assert_raises(ActiveRecord::RecordInvalid) { Forum::Thread::MovePosts.([@first.id], @source, destination) }
    assert_equal [@source, 2], [@first.reload.thread, @first.number]
  end
end
