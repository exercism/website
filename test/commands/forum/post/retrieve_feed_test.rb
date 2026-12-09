require "test_helper"

class Forum::Post::RetrieveFeedTest < ActiveSupport::TestCase
  test "gives at most 100 posts, whatever limit is asked for" do
    thread = create :forum_thread
    now = Time.current
    101.times do |i|
      Forum::Post.insert!({ thread_id: thread.id, user_id: thread.user_id, number: i + 1, content_markdown: "x",
                            content_html: "<p>x</p>", moderation_status: 0, created_at: now, updated_at: now })
    end

    assert_equal 100, Forum::Post::RetrieveFeed.(nil, limit: 5000).to_a.size
    assert_equal 100, Forum::Post::RetrieveFeed.(nil).to_a.size
    assert_equal 1, Forum::Post::RetrieveFeed.(nil, limit: 0).to_a.size
  end

  test "gives posts in id order after since" do
    thread = create :forum_thread
    posts = Array.new(3) { create :forum_post, thread: }

    assert_equal posts.last(2), Forum::Post::RetrieveFeed.(nil, since: posts.first.id).to_a
  end
end
