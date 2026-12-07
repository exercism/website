require "test_helper"

class Forum::SerializePostTest < ActiveSupport::TestCase
  test "serializes a post" do
    freeze_time do
      thread = create :forum_thread
      first = create :forum_post, thread: thread
      user = create :user, handle: "bob"
      post = create :forum_post, thread:, user:, reply_to_post: first, content_markdown: "Thanks *a lot*", likes_count: 4
      thread.update!(resolution_post: post)

      expected = {
        id: post.id,
        thread_id: thread.id,
        number: 2,
        author: { handle: "bob", avatar_url: user.avatar_url, flair: nil, reputation: "0", profile_url: nil },
        reply_to_post_number: 1,
        content_markdown: "Thanks *a lot*",
        content_html: "<p>Thanks <em>a lot</em></p>\n",
        likes_count: 4,
        revisions_count: 0,
        is_resolution: true,
        created_at: Time.current.iso8601,
        edited_at: nil,
        is_deleted: false,
        is_being_checked: false
      }

      assert_equal expected, Forum::SerializePost.(post.reload, nil)
    end
  end

  test "a deleted post is a placeholder for everyone but staff" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create :forum_post, thread:, content_markdown: "Secret", likes_count: 3, deleted_at: Time.current

    [nil, deleted.user, create(:user)].each do |viewer|
      data = Forum::SerializePost.(deleted, viewer)

      assert data[:is_deleted]
      assert_equal 2, data[:number]
      assert_nil data[:author]
      assert_equal "", data[:content_markdown]
      assert_equal "", data[:content_html]
      assert_equal 0, data[:likes_count]
    end

    moderator_view = Forum::SerializePost.(deleted, create(:user, roles: [:moderator]))
    assert moderator_view[:is_deleted]
    assert_equal "Secret", moderator_view[:content_markdown]
    assert_equal deleted.user.handle, moderator_view[:author][:handle]
  end

  test "a post being checked is a placeholder for everyone, moderators included" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    flagged = create :forum_post, thread:, content_markdown: "Buy my course", moderation_status: :flagged

    [nil, flagged.user, create(:user), create(:user, roles: [:moderator])].each do |viewer|
      data = Forum::SerializePost.(flagged, viewer)

      assert data[:is_being_checked]
      refute data[:is_deleted]
      assert_nil data[:author]
      assert_equal "", data[:content_markdown]
      assert_equal "", data[:content_html]
    end
  end

  test "a reply to a deleted post still links to it" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create :forum_post, thread:, deleted_at: Time.current
    reply = create :forum_post, thread:, reply_to_post: deleted

    assert_equal 2, Forum::SerializePost.(reply.reload, nil)[:reply_to_post_number]
  end
end
