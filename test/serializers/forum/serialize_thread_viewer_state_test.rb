require "test_helper"

class Forum::SerializeThreadViewerStateTest < ActiveSupport::TestCase
  test "has what the user liked and can edit among the posts" do
    user = create :user
    thread = create(:forum_thread, user:)
    first = create(:forum_post, thread:, user:)
    theirs = create(:forum_post, thread:)
    reply = create(:forum_post, thread:, user:)
    Forum::Post::Like.(theirs, user)
    Forum::Post::Like.(create(:forum_post), user)

    assert_equal({
      liked_post_ids: [theirs.id],
      editable_post_ids: [first.id, reply.id],
      deletable_post_ids: [first.id, reply.id],
      # Someone else has replied, so deleting the opening post keeps the thread.
      deleting_opening_post_deletes_thread: false,
      can_delete_thread: false,
      can_edit_title: true,
      can_mark_resolution: true,
      can_reply: true,
      is_watching: false,
      can_report: false,
      reported_post_ids: []
    }, Forum::SerializeThreadViewerState.(thread, Forum::Post::RetrieveForThread.(thread), user))
  end

  test "nothing can be edited in a locked thread, but replies can be deleted" do
    user = create :user
    thread = create :forum_thread, locked_at: Time.current
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:, user:)

    actual = Forum::SerializeThreadViewerState.(thread, Forum::Post::RetrieveForThread.(thread), user)

    assert_empty actual[:editable_post_ids]
    assert_equal [reply.id], actual[:deletable_post_ids]
    refute actual[:can_mark_resolution]
  end

  test "a moderator can edit and reply in a locked thread" do
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread, locked_at: Time.current
    post = create(:forum_post, thread:)

    actual = Forum::SerializeThreadViewerState.(thread, [post], moderator)

    assert_equal [post.id], actual[:editable_post_ids]
    assert actual[:can_edit_title]
    assert actual[:can_reply]
  end

  test "only a moderator can rename a locked thread" do
    author = create :user
    thread = create :forum_thread, user: author, locked_at: Time.current
    post = create(:forum_post, thread:, user: author)

    refute Forum::SerializeThreadViewerState.(thread, [post], author)[:can_edit_title]
    assert Forum::SerializeThreadViewerState.(thread, [post], create(:user, roles: [:moderator]))[:can_edit_title]
  end

  test "nobody else can reply in a locked thread" do
    thread = create :forum_thread, locked_at: Time.current

    refute Forum::SerializeThreadViewerState.(thread, [], create(:user))[:can_reply]
  end

  test "has whether the user can report, and the posts they have reported" do
    create :user, :system
    reporter = create :user, roles: [:staff]
    thread = create :forum_thread
    reported = create(:forum_post, thread:)
    other = create(:forum_post, thread:)
    Moderation::ReportContent.(reported, reporter, "Rude")
    Moderation::ReportContent.(create(:forum_post), reporter, "Rude")

    actual = Forum::SerializeThreadViewerState.(thread, Forum::Post::RetrieveForThread.(thread), reporter)

    assert actual[:can_report]
    assert_equal [reported.id], actual[:reported_post_ids]
    refute_includes actual[:reported_post_ids], other.id
  end

  test "nil for a signed-out visitor" do
    assert_nil Forum::SerializeThreadViewerState.(create(:forum_thread), [], nil)
  end
end
