require "test_helper"

class Markdown::ParseForConversationsTest < ActiveSupport::TestCase
  test "renders markdown with links that get nofollow" do
    html = Markdown::ParseForConversations.("Hello **there**, see [a site](https://example.com)")

    assert_includes html, "<strong>there</strong>"
    assert_includes html, 'rel="noreferrer nofollow"'
  end

  test "lowers headings by two levels, without ids" do
    assert_equal "<h3>Title</h3>\n", Markdown::ParseForConversations.("# Title")
  end

  test "strips what forum posts strip" do
    html = Markdown::ParseForConversations.(<<~MD)
      <a href="/x" class="btn-primary" style="position:fixed">Click</a>

      <form action="/users/sign_out" method="post"><button>Go</button></form>

      <iframe src="https://evil.example"></iframe>
    MD

    refute_match(/class=|style=|<form|<button|<iframe/, html)
  end

  test "keeps video links as links" do
    html = Markdown::ParseForConversations.("[video](https://www.youtube.com/embed/abc)")

    refute_includes html, "<iframe"
    assert_includes html, 'href="https://www.youtube.com/embed/abc"'
  end

  test "shows other sites' images as links" do
    html = Markdown::ParseForConversations.("![A cat](https://elsewhere.example.com/x.png)")

    assert_includes html, '<a href="https://elsewhere.example.com/x.png" rel="nofollow">A cat</a>'
    refute_includes html, "<img"
  end

  test "renders math" do
    html = Markdown::ParseForConversations.("Area is [math]\\pi r^2[/math]\n\n[math]\nx_1 * x_2\n[/math]")

    assert_includes html, %(<code data-math="inline">\\pi r^2</code>)
    assert_includes html, %(<pre data-math="display">x_1 * x_2</pre>)
  end

  test "leaves @mentions as text" do
    create :user, handle: "someone"

    assert_equal "<p>Hi @someone</p>\n", Markdown::ParseForConversations.("Hi @someone")
  end

  test "turns shortcodes into emoji outside code" do
    html = Markdown::ParseForConversations.("Thanks :+1: `:+1:`")

    assert_includes html, "Thanks 👍 <code>:+1:</code>"
  end

  test "links bare URLs" do
    html = Markdown::ParseForConversations.("see https://example.com/a.")

    assert_includes html, %(<a href="https://example.com/a" target="_blank" rel="noreferrer nofollow">https://example.com/a</a>.)
  end
end
