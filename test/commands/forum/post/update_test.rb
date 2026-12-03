require "test_helper"

class Forum::Post::UpdateTest < ActiveSupport::TestCase
  test "keeps the replaced version as a revision" do
    post = create :forum_post, content_markdown: "First version"

    freeze_time do
      Forum::Post::Update.(post, post.user, "Second version")
      Forum::Post::Update.(post, post.user, "Third version")

      post.reload
      assert_equal "Third version", post.content_markdown
      assert_equal "<p>Third version</p>\n", post.content_html
      assert_equal 2, post.revisions_count
      assert_equal Time.current, post.edited_at
      assert_equal [[1, "First version"], [2, "Second version"]], post.revisions.pluck(:number, :content_markdown)
    end
  end

  test "records a moderator as the editor of someone else's post" do
    post = create :forum_post, content_markdown: "First version"
    moderator = create :user, roles: [:moderator]

    Forum::Post::Update.(post, moderator, "Second version")

    assert_equal moderator, post.revisions.last.user
    refute_equal moderator, post.user
  end

  test "does nothing if the content is unchanged" do
    post = create :forum_post, content_markdown: "Same"

    Forum::Post::Update.(post, post.user, "Same")

    assert_equal 0, post.reload.revisions_count
    assert_nil post.edited_at
  end

  test "rejects a deleted post" do
    post = create :forum_post, deleted_at: Time.current

    assert_raises(Forum::PostDeletedError) { Forum::Post::Update.(post, post.user, "New") }
  end
end
