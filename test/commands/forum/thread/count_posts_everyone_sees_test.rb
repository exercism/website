require "test_helper"

class Forum::Thread::CountPostsEveryoneSeesTest < ActiveSupport::TestCase
  test "counts the posts everyone sees and the number of the last of them" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    create(:forum_post, thread:)
    create :forum_post, thread:, moderation_status: :unclassified

    assert_equal({ posts_count: 2, last_visible_post_number: 2 }, Forum::Thread::CountPostsEveryoneSees.(thread))
  end

  test "a thread with no posts" do
    assert_equal({ posts_count: 0, last_visible_post_number: 0 }, Forum::Thread::CountPostsEveryoneSees.(create(:forum_thread)))
  end
end
