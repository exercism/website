require "test_helper"

# Every write that changes what a thread's page shows tells the people who have
# it open.
class Forum::Thread::NotifyReadersTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    create :user, :system
    @thread = create :forum_thread
    @opening = create :forum_post, thread: @thread, user: @thread.user
    @reply = create :forum_post, thread: @thread
    @moderator = create :user, roles: [:moderator]
  end

  test "says only that something changed" do
    assert_broadcast_on(stream(@thread), { __inertia: { event: "refresh" } }) do
      Forum::Thread::NotifyReaders.(@thread)
    end
  end

  test "waits until the transaction commits" do
    ActiveRecord::Base.transaction do
      Forum::Thread::NotifyReaders.(@thread)

      assert_no_broadcasts stream(@thread)
    end

    assert_broadcasts stream(@thread), 1
  end

  test "a new reply" do
    assert_notifies { Forum::Post::Create.(@thread, create(:user), "Hello") }
  end

  test "an edit" do
    assert_notifies { Forum::Post::Update.(@reply, @reply.user, "Something else") }
  end

  test "deleting a reply, an opening post and a thread" do
    assert_notifies { Forum::Post::Delete.(create(:forum_post, thread: @thread)) }
    assert_notifies { Forum::Post::Delete.(@opening) }
    assert_notifies { Forum::Thread::Delete.(@thread) }
  end

  test "liking and unliking" do
    assert_notifies { Forum::Post::Like.(@reply, @moderator) }
    assert_notifies { Forum::Post::Unlike.(@reply, @moderator) }
  end

  test "marking and unmarking the resolution" do
    assert_notifies { Forum::Thread::MarkResolution.(@thread, @reply, @moderator) }
    assert_notifies { Forum::Thread::UnmarkResolution.(@thread) }
  end

  test "renaming the thread" do
    assert_notifies { Forum::Thread::UpdateTitle.(@thread, "A new title") }
  end

  test "a moderator changing the thread" do
    assert_notifies { Forum::Thread::Update.(@thread, locked: true) }
  end

  test "moving posts, in both threads" do
    other = create(:forum_post).thread

    assert_notifies(@thread, other) { Forum::Thread::MovePosts.([@reply.id], @thread, other) }
  end

  test "flagging and approving a post" do
    assert_notifies { Moderation::UpdateContentStatus.(@reply, :flagged) }
    assert_notifies { Moderation::UpdateContentStatus.(@reply, :approved, actor: @moderator) }
  end

  test "an author going into purgatory and being disabled" do
    assert_notifies do
      perform_enqueued_jobs { Moderation::UpdateUserStatus.(@reply.user, :purgatory, User.system_user) }
    end
    assert_notifies do
      perform_enqueued_jobs { Moderation::UpdateUserStatus.(@reply.user, :disabled, @moderator) }
    end
  end

  test "tells the thread's category, unless the lists don't show the change" do
    assert_broadcasts category_stream(@thread.category), 1 do
      Forum::Thread::NotifyReaders.(@thread)
    end

    assert_no_broadcasts_to_lists { Forum::Post::Like.(@reply, @moderator) }
    assert_no_broadcasts_to_lists { Forum::Post::Unlike.(@reply, @moderator) }
  end

  test "tells both categories when a thread moves between them" do
    from = @thread.category
    to = Forum::Category.find(:programming)

    assert_broadcasts category_stream(from), 1 do
      assert_broadcasts category_stream(to), 1 do
        Forum::Thread::Update.(@thread, category: to)
      end
    end
  end

  private
  def assert_no_broadcasts_to_lists(&) = assert_no_broadcasts(category_stream(@thread.category), &)
  def category_stream(category) = "inertia:forum_category:#{category.key}"

  def assert_notifies(*threads, &block)
    threads = [@thread] if threads.empty?
    before = threads.map { |thread| broadcasts(stream(thread)).size }
    yield

    threads.zip(before) { |thread, count| assert_operator broadcasts(stream(thread)).size, :>, count }
  end

  def stream(thread) = "inertia:#{thread.to_gid_param}"
end
