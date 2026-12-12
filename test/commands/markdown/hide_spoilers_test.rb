require "test_helper"

class Markdown::HideSpoilersTest < ActiveSupport::TestCase
  PLACEHOLDER = "(spoiler hidden)".freeze

  test "an inline spoiler becomes an inline placeholder" do
    html = Markdown::ParseForForum.("The answer is [spoiler]42[/spoiler].")

    assert_equal "<p>The answer is <em>(spoiler hidden)</em>.</p>", hide(html).strip
  end

  test "a block spoiler becomes a paragraph" do
    html = Markdown::ParseForForum.("Before\n[spoiler]\n```ruby\nputs 42\n```\n[/spoiler]\nAfter")

    assert_equal "<p>Before</p><p><em>(spoiler hidden)</em></p><p>After</p>", hide(html).gsub(/>\s+</, "><").strip
  end

  test "a details block becomes a paragraph, summary and all" do
    html = Markdown::ParseForConversations.("Hi\n\n<details><summary>Answer</summary>\n\n42\n\n</details>")

    assert_equal "<p>Hi</p><p><em>(spoiler hidden)</em></p>", hide(html).gsub(/>\s+</, "><").strip
  end

  test "a details block within a paragraph becomes an inline placeholder" do
    html = Markdown::ParseForConversations.("Look: <details><summary>x</summary>y</details>")

    assert_equal "<p>Look: <em>(spoiler hidden)</em></p>", hide(html).strip
  end

  test "a spoiler inside a details block makes one placeholder" do
    html = Markdown::ParseForForum.("<details>\n\n[spoiler]42[/spoiler]\n\n</details>")

    assert_equal "<p><em>(spoiler hidden)</em></p>", hide(html).gsub(/>\s+</, "><").strip
  end

  test "html without spoilers stays the same" do
    html = Markdown::ParseForForum.("Use `[spoiler]` and **bold**")

    assert_equal html, hide(html)
  end

  test "a class an author writes doesn't hide anything" do
    html = Markdown::ParseForForum.(%(<span class="spoiler">42</span>))

    assert_includes hide(html), "42"
  end

  private
  def hide(html) = Markdown::HideSpoilers.(html, PLACEHOLDER)
end
