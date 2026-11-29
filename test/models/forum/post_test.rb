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

  test "editable_by? only the author" do
    post = create :forum_post

    assert post.editable_by?(post.user)
    refute post.editable_by?(create(:user))
    refute post.editable_by?(nil)
  end

  test "editable_by? the author of a post in a closed thread only if they are staff" do
    author = create :user
    staff = create :user, :maintainer_admin
    thread = create :forum_thread, closed_at: Time.current

    refute create(:forum_post, thread:, user: author).editable_by?(author)
    assert create(:forum_post, thread:, user: staff).editable_by?(staff)
  end
end
