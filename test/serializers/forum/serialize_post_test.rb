require "test_helper"

class Forum::SerializePostTest < ActiveSupport::TestCase
  test "serializes a post" do
    freeze_time do
      thread = create :forum_thread
      first = create :forum_post, thread: thread
      user = create :user, handle: "bob"
      post = create :forum_post, thread:, user:, reply_to_post: first, content_markdown: "Thanks *a lot*", likes_count: 4
      thread.update!(solution_post: post)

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
        is_solution: true,
        created_at: Time.current.iso8601,
        edited_at: nil,
        is_deleted: false
      }

      assert_equal expected, Forum::SerializePost.(post.reload)
    end
  end

  test "shows no reply link to a deleted post" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create :forum_post, thread:, deleted_at: Time.current
    reply = create :forum_post, thread:, reply_to_post: deleted

    assert_nil Forum::SerializePost.(reply.reload)[:reply_to_post_number]
  end
end
