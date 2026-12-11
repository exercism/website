require "test_helper"

class Markdown::ShowLinkTitlesTest < ActiveSupport::TestCase
  test "shows an Exercism page's title in place of a bare address" do
    create :track, slug: "bash", title: "Bash"

    html = Markdown::ParseForForum.("See https://exercism.org/tracks/bash for more.\n\nhttps://exercism.org/tracks/bash")

    assert_equal 2, html.scan(%(<a href="https://exercism.org/tracks/bash" rel="nofollow">Bash on Exercism</a>)).size
    assert_includes html, "See <a"
  end

  test "keeps the text an author wrote" do
    create :track, slug: "bash", title: "Bash"

    html = Markdown::ParseForForum.("[my favourite](https://exercism.org/tracks/bash)")

    assert_includes html, ">my favourite</a>"
  end

  test "shows another site's title once it has been fetched" do
    create :link_title, url: "https://example.com/post", title: "A <b>bold</b> & bright post"
    create :link_title, url: "https://example.com/failed", title: nil

    html = Markdown::ParseForConversations.("https://example.com/post and www.example.com/none and https://example.com/failed")

    assert_includes html, ">A &lt;b&gt;bold&lt;/b&gt; &amp; bright post</a>"
    assert_includes html, ">https://example.com/failed</a>"
    assert_includes html, ">www.example.com/none</a>"
  end

  test "matches an address with characters that the link encodes" do
    create :link_title, url: "https://ja.wikipedia.org/wiki/%E6%97%A5%E6%9C%AC", title: "日本 - Wikipedia"

    assert_includes Markdown::ParseForForum.("https://ja.wikipedia.org/wiki/日本"), ">日本 - Wikipedia</a>"
  end

  test "caps a long title" do
    create :link_title, url: "https://example.com/long", title: "x" * 300

    html = Markdown::ParseForForum.("https://example.com/long")

    assert_includes html, ">#{'x' * (LinkTitle::MAX_TITLE_LENGTH - 3)}...</a>"
  end

  test "doesn't turn a title into emoji, mentions or math" do
    create :user, handle: "someone"
    create :link_title, url: "https://example.com/x", title: ":rocket: @someone [math]x[/math]"

    assert_includes Markdown::ParseForForum.("https://example.com/x"), ">:rocket: @someone [math]x[/math]</a>"
  end

  test "leaves links in code alone" do
    create :link_title, url: "https://example.com/x", title: "Title"

    assert_includes Markdown::ParseForForum.("`https://example.com/x`"), "<code>https://example.com/x</code>"
  end
end
