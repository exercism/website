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

  test "fetches the titles of the edited post's links later" do
    post = create :forum_post

    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "LinkTitle::FetchForContent" }) do
      Forum::Post::Update.(post, post.user, "See www.example.com")
    end
  end

  test "does nothing if the content is unchanged" do
    post = create :forum_post, content_markdown: "Same"

    Forum::Post::Update.(post, post.user, "Same")

    assert_equal 0, post.reload.revisions_count
    assert_nil post.edited_at
  end

  test "rejects a deleted opening post" do
    post = create :forum_post, number: 1, deleted_at: Time.current

    assert_raises(Forum::PostDeletedError) { Forum::Post::Update.(post, post.user, "New") }
  end

  test "an edit goes through moderation again" do
    author = create :user, roles: []
    post = create :forum_post, user: author, moderation_status: :checked

    Forum::Post::Update.(post, author, "Changed")

    assert post.reload.moderation_unchecked_presume_unsafe?
  end

  test "an edit that changes nothing is not checked again" do
    post = create :forum_post, moderation_status: :checked

    Forum::Post::Update.(post, post.user, post.content_markdown)

    assert post.reload.moderation_checked?
  end

  test "editing a post doesn't mean the thread is scored for reputation again" do
    post = create :forum_post, thread: create(:forum_thread, reputation_awarded: true)

    Forum::Post::Update.(post, post.user, "Second version")

    assert post.thread.reload.reputation_awarded?
  end
end
