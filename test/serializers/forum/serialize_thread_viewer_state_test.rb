require "test_helper"

class Forum::SerializeThreadViewerStateTest < ActiveSupport::TestCase
  test "has what the user liked and can edit among the posts" do
    user = create :user
    thread = create(:forum_thread, user:)
    mine = create(:forum_post, thread:, user:)
    theirs = create(:forum_post, thread:)
    Forum::Post::Like.(theirs, user)
    Forum::Post::Like.(create(:forum_post), user)

    assert_equal({
      liked_post_ids: [theirs.id],
      editable_post_ids: [mine.id],
      deletable_post_ids: [mine.id],
      can_mark_solution: true
    }, Forum::SerializeThreadViewerState.(thread, Forum::Post::RetrieveForThread.(thread, user), user))
  end

  test "nothing can be edited in a closed thread" do
    user = create :user
    thread = create :forum_thread, closed_at: Time.current
    create(:forum_post, thread:, user:)

    actual = Forum::SerializeThreadViewerState.(thread, Forum::Post::RetrieveForThread.(thread, user), user)

    assert_empty actual[:editable_post_ids]
    assert_empty actual[:deletable_post_ids]
    refute actual[:can_mark_solution]
  end

  test "nil for a signed-out visitor" do
    assert_nil Forum::SerializeThreadViewerState.(create(:forum_thread), [], nil)
  end
end
