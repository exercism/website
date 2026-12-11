require "test_helper"

class Forum::Post::RetrieveForThreadTest < ActiveSupport::TestCase
  test "returns a page of posts in order" do
    thread = create :forum_thread
    posts = Array.new(5) { create :forum_post, thread: }

    assert_equal posts[0, 2], Forum::Post::RetrieveForThread.(thread.reload, per: 2).to_a
    assert_equal posts[2, 2], Forum::Post::RetrieveForThread.(thread, page: 2, per: 2).to_a
  end

  test "returns the page that holds a post number" do
    thread = create :forum_thread
    posts = Array.new(5) { create :forum_post, thread: }

    assert_equal [posts[4]], Forum::Post::RetrieveForThread.(thread.reload, post_number: 5, per: 2).to_a
  end

  test "returns the last page for a post number past the last post" do
    thread = create :forum_thread
    posts = Array.new(4) { create :forum_post, thread: }

    assert_equal posts[2, 2], Forum::Post::RetrieveForThread.(thread.reload, post_number: 5, per: 2).to_a
    assert_equal posts[2, 2], Forum::Post::RetrieveForThread.(thread, post_number: 99, per: 2).to_a
  end

  test "includes a deleted opening post, which shows as a placeholder" do
    thread = create :forum_thread
    posts = Array.new(3) { create :forum_post, thread: }
    posts[0].update!(deleted_at: Time.current)

    assert_equal posts, Forum::Post::RetrieveForThread.(thread).to_a
  end

  test "returns the page where a deleted post was" do
    thread = create :forum_thread
    posts = Array.new(5) { create :forum_post, thread: }
    Forum::Post::Delete.(posts[2])

    assert_equal [posts[3], posts[4]], Forum::Post::RetrieveForThread.(thread, post_number: 3, per: 2).to_a
  end
end
