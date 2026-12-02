require "test_helper"

class Forum::Post::RetrieveForThreadTest < ActiveSupport::TestCase
  test "returns a page of posts in order" do
    thread = create :forum_thread
    posts = Array.new(5) { create :forum_post, thread: }

    assert_equal posts[0, 2], Forum::Post::RetrieveForThread.(thread.reload, nil, per: 2).to_a
    assert_equal posts[2, 2], Forum::Post::RetrieveForThread.(thread, nil, page: 2, per: 2).to_a
  end

  test "returns the page that holds a post number" do
    thread = create :forum_thread
    posts = Array.new(5) { create :forum_post, thread: }

    assert_equal [posts[4]], Forum::Post::RetrieveForThread.(thread.reload, nil, post_number: 5, per: 2).to_a
  end

  test "leaves out deleted posts, except for their author" do
    thread = create :forum_thread
    author = create :user
    shown = create(:forum_post, thread:)
    deleted = create(:forum_post, thread:, user: author, deleted_at: Time.current)

    assert_equal [shown], Forum::Post::RetrieveForThread.(thread, create(:user)).to_a
    assert_equal [shown, deleted], Forum::Post::RetrieveForThread.(thread, author).to_a
  end

  test "counts only visible posts to find a post number's page" do
    thread = create :forum_thread
    posts = Array.new(5) { create :forum_post, thread: }
    posts[1].update!(deleted_at: Time.current)

    # Posts 1, 3 and 4 fit on the first two pages, so post 5 is on page 2.
    assert_equal [posts[4]], Forum::Post::RetrieveForThread.(thread, nil, post_number: 5, per: 2).to_a
  end
end
