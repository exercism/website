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
end
