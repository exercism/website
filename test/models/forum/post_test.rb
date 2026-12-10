require "test_helper"

class Forum::PostTest < ActiveSupport::TestCase
  test "renders markdown to html when saved" do
    post = create :forum_post, content_markdown: "Hello **there**"

    assert_equal "<p>Hello <strong>there</strong></p>\n", post.content_html
  end

  test "marks code blocks with their language for highlighting" do
    post = create :forum_post, content_markdown: "```ruby\nputs 1\n```"

    assert_includes post.content_html, '<code class="language-ruby">'
  end

  test "keeps details blocks for spoilers" do
    post = create :forum_post, content_markdown: "<details><summary>Spoiler</summary>\n\nThe answer\n\n</details>"

    assert_includes post.content_html, "<details><summary>Spoiler</summary>"
    assert_includes post.content_html, "<p>The answer</p>"
  end

  test "adds nofollow to links" do
    post = create :forum_post, content_markdown: "[site](https://example.com)"

    assert_includes post.content_html, 'rel="noreferrer nofollow"'
  end

  test "strips scripts" do
    post = create :forum_post, content_markdown: "<script>alert(1)</script>"

    refute_includes post.content_html, "<script>"
  end

  test "keeps headings below the thread title" do
    post = create :forum_post, content_markdown: "# Big\n\n## Smaller"

    assert_includes post.content_html, "<h2"
    assert_includes post.content_html, "<h3"
  end

  test "renders mentions when saved" do
    create :user, handle: "mentioned"
    post = create :forum_post, content_markdown: "Hi @mentioned"

    assert_includes post.content_html, '<strong class="mention">@mentioned</strong>'
  end

  test "render_content_html! re-renders from the markdown" do
    post = create :forum_post, content_markdown: "Hi @later"
    create :user, handle: "later"

    post.render_content_html!

    assert_includes post.reload.content_html, '<strong class="mention">@later</strong>'
  end

  test "editable_by? the author and moderators" do
    post = create :forum_post

    assert post.editable_by?(post.user)
    assert post.editable_by?(create(:user, roles: [:moderator]))
    refute post.editable_by?(create(:user))
    refute post.editable_by?(nil)
  end

  test "editable_by? in a locked thread only moderators" do
    author = create :user
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread, locked_at: Time.current
    post = create(:forum_post, thread:, user: author)

    refute post.editable_by?(author)
    assert post.editable_by?(moderator)
  end

  test "editable_by? and deletable_by? nobody once it is deleted" do
    post = create :forum_post, deleted_at: Time.current

    refute post.editable_by?(post.user)
    refute post.deletable_by?(post.user)
  end

  test "deletable_by? the author of a reply, even in a locked thread, and moderators" do
    thread = create :forum_thread, locked_at: Time.current
    create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:)

    assert reply.deletable_by?(reply.user)
    refute reply.deletable_by?(create(:user))
    assert reply.deletable_by?(create(:user, roles: [:moderator]))
  end

  test "deletable_by? the opening post follows the thread's rule" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)

    assert first.deletable_by?(thread.user)
    create(:forum_post, thread:)
    refute first.deletable_by?(thread.user)
  end

  test "content_visible_to? shows a deleted post's content to moderators only" do
    post = create :forum_post, deleted_at: Time.current

    assert post.content_visible_to?(create(:user, roles: [:moderator]))
    refute post.content_visible_to?(post.user)
    refute post.content_visible_to?(create(:user))
    refute post.content_visible_to?(nil)
  end

  test "a flagged reply stays the thread's last post, and only its author and moderators read it" do
    create :user, :system
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = create(:forum_post, thread:)
    thread.update!(last_posted_at: reply.created_at, last_post_user: reply.user)

    Moderation::UpdateContentStatus.(reply, :flagged)
    assert_equal reply.user, thread.reload.last_post_user
    assert reply.reload.content_visible_to?(create(:user, roles: [:moderator]))
    assert reply.content_visible_to?(reply.user)
    refute reply.content_visible_to?(create(:user))
    refute reply.shown_to_others?

    Moderation::ApprovePost.(reply, create(:user, roles: [:moderator]))
    assert reply.reload.content_visible_to?(create(:user))
    assert reply.shown_to_others?
  end

  test "listed_for leaves out posts waiting for Jev, apart from the author's own and for moderators" do
    thread = create :forum_thread
    shown = create(:forum_post, thread:)
    waiting = create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    unclassified = create :forum_post, thread:, moderation_status: :unclassified
    safe = create :forum_post, thread:, moderation_status: :unchecked_presume_safe
    flagged = create :forum_post, thread:, moderation_status: :flagged

    assert_equal [shown, safe, flagged], thread.posts.listed_for(nil).to_a
    assert_equal [shown, safe, flagged], thread.posts.listed_for(create(:user)).to_a
    assert_equal [shown, waiting, safe, flagged], thread.posts.listed_for(waiting.user).to_a
    assert_equal [shown, waiting, unclassified, safe, flagged], thread.posts.listed_for(create(:user, roles: [:moderator])).to_a
  end

  test "shown_to_others leaves out posts that are waiting, flagged, or by authors in purgatory or disabled" do
    thread = create :forum_thread
    shown = create(:forum_post, thread:)
    safe = create :forum_post, thread:, moderation_status: :unchecked_presume_safe
    create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    create :forum_post, thread:, moderation_status: :flagged
    create :forum_post, thread:, user: create(:user, moderation_status: :purgatory)
    create :forum_post, thread:, user: create(:user, moderation_status: :disabled)

    assert_equal [shown, safe], thread.posts.shown_to_others.to_a
  end

  test "rejecting a reply deletes it" do
    create :user, :system
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = create :forum_post, thread:, moderation_status: :flagged

    Moderation::UpdateContentStatus.(reply, :rejected, actor: create(:user, roles: [:moderator]))

    assert reply.reload.deleted?
  end
end
