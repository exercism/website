require "test_helper"

class Forum::Post::LikeTest < ActiveSupport::TestCase
  test "likes once and unlikes" do
    post = create :forum_post
    user = create :user

    Forum::Post::Like.(post, user)
    Forum::Post::Like.(post, user)
    assert_equal 1, post.reload.likes_count
    assert_equal 1, post.thread.reload.likes_count

    Forum::Post::Unlike.(post, user)
    Forum::Post::Unlike.(post, user)
    assert_equal 0, post.reload.likes_count
    assert_equal 0, post.thread.reload.likes_count
  end

  test "locks the thread before anything else, as deleting does" do
    post = create :forum_post
    user = create :user

    [-> { Forum::Post::Like.(post, user) }, -> { Forum::Post::Unlike.(post, user) }].each do |action|
      writes = []
      counter = ->(*, payload) { writes << payload[:sql] if payload[:sql].match?(/\A(INSERT|UPDATE|DELETE)|FOR UPDATE/) }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { action.() }

      assert_match(/FROM "forum_threads".*FOR UPDATE/, writes.first)
    end
  end

  test "refuses a post deleted since it was loaded" do
    post = create :forum_post
    Forum::Post.where(id: post.id).delete_all

    assert_raises(ActiveRecord::RecordNotFound) { Forum::Post::Like.(post, create(:user)) }
    refute Forum::Like.exists?
  end
end
