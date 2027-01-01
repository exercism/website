require "test_helper"

class Markdown::ParseForForumTest < ActiveSupport::TestCase
  test "keeps what posts use" do
    markdown = <<~MD
      ## Heading

      Some `code`, **bold** and a [link](https://example.com).

      ```ruby
      puts 1
      ```

      <details><summary>Spoiler</summary>

      Hidden

      </details>

      ![A cat](/cat.png)
    MD

    html = Markdown::ParseForForum.(markdown)

    assert_includes html, "<h3>Heading</h3>"
    assert_includes html, %(<code class="language-ruby">)
    assert_includes html, "<details><summary>Spoiler</summary>"
    assert_includes html, %(<img src="/cat.png" alt="A cat">)
    assert_includes html, %(<a href="https://example.com" target="_blank" rel="noreferrer nofollow">link</a>)
  end

  test "keeps mentions" do
    create :user, handle: "someone"

    assert_match %r{<strong class="mention" title="[^"]+">@someone</strong>}, Markdown::ParseForForum.("Hi @someone")
  end

  {
    "a borrowed class" => %(<a href="/x" class="btn-primary">Click</a>),
    "a fake mention" => %(<a href="/x" class="mention">@iHiD</a>),
    "a class on code that isn't a language" => %(<code class="btn-primary">x</code>),
    "an id" => %(<p id="site-header">x</p>),
    "a style" => %(<a href="/x" style="position:fixed;top:0">x</a>),
    "a data attribute" => %(<a href="/x" data-endpoint="/api/v2/x" data-turbo="true">x</a>),
    "an event handler" => %(<img src="x" onerror="alert(1)">),
    "a javascript link" => %(<a href="javascript:alert(1)">x</a>),
    "a form" => %(<form action="/users/sign_out" method="post"><input type="submit" value="Go"><button>Go</button></form>),
    "a text area" => %(<textarea>x</textarea><select><option>x</option></select>),
    "an iframe" => %(<iframe src="https://evil.example"></iframe>),
    "a script" => %(<script>alert(1)</script>),
    "an object" => %(<object data="x"></object><embed src="x">),
    "a style element" => %(<style>body { display: none }</style>)
  }.each do |name, input|
    test "strips #{name}" do
      html = Markdown::ParseForForum.(input)

      refute_match(/class=|id=|style=|data-|onerror|javascript:/i, html)
      refute_match(/<(form|input|button|textarea|select|iframe|script|object|embed|style)/i, html)
    end
  end

  test "strips audio and video, and a src on anything but an image" do
    html = Markdown::ParseForForum.(<<~HTML)
      <video src="https://elsewhere.example/a.mp4" poster="https://elsewhere.example/a.png"><source src="https://elsewhere.example/b.mp4"><track src="https://elsewhere.example/c.vtt"></video>
      <audio src="https://elsewhere.example/a.mp3">Fallback</audio>
      <p src="https://elsewhere.example/d.png">Text</p>
    HTML

    refute_match(/<(video|audio|source|track)|elsewhere/i, html)
    assert_includes html, "<p>Text</p>"
  end

  test "gives links written as HTML rel=nofollow" do
    html = Markdown::ParseForForum.(<<~HTML)
      <a href="https://example.com/a">A</a> <a href="/b" rel="noopener">B</a> <a href="https://example.com/c" rel="nofollow">C</a>
    HTML

    assert_includes html, %(<a href="https://example.com/a" rel="nofollow">A</a>)
    assert_includes html, %(<a href="/b" rel="noopener nofollow">B</a>)
    assert_includes html, %(<a href="https://example.com/c" rel="nofollow">C</a>)
  end

  test "keeps footnote links working, with prefixed ids" do
    html = Markdown::ParseForForum.("Text[^1] and more[^note].\n\n[^1]: First.\n[^note]: Second.\n")
    prefix = html[/id="(user-content-\h{8}-)fnref-1"/, 1]

    assert prefix
    assert_includes html, %(<a href="##{prefix}fn-1" id="#{prefix}fnref-1">1</a>)
    assert_includes html, %(<a href="##{prefix}fn-note" id="#{prefix}fnref-note">2</a>)
    assert_includes html, %(<li id="#{prefix}fn-1">)
    assert_includes html, %(<li id="#{prefix}fn-note">)
    assert_includes html, %(<a href="##{prefix}fnref-1">↩\uFE0E</a>)
    assert_includes html, %(<a href="##{prefix}fnref-note">↩\uFE0E</a>)
  end

  test "gives two posts' footnotes different ids, and the same post the same ids each time" do
    ids = ->(markdown) { Nokogiri::HTML.fragment(Markdown::ParseForForum.(markdown)).css("[id]").map { |node| node["id"] } }

    first = ids.("One[^1]\n\n[^1]: A note.\n")
    second = ids.("Two[^1]\n\n[^1]: Another note.\n")

    assert_empty first & second
    assert_equal first, ids.("One[^1]\n\n[^1]: A note.\n")
  end

  test "keeps an id only on footnote elements" do
    html = Markdown::Parse.(<<~HTML, strict: true)
      <p id="site-header">x</p>
      <li id="main">y</li>
      <a id="fn-1" href="/x">z</a>
      <li id="fnref-1">w</li>
      <div id="fn-2">v</div>
      <li id="fn-3 onclick=alert(1)">u</li>
      <a id="fnref-4&quot;">t</a>
      <li id="fn-5">ok</li>
    HTML

    assert_equal(1, Nokogiri::HTML.fragment(html).css("[id]").size)
    assert_match(/\Auser-content-\h{8}-fn-5\z/, Nokogiri::HTML.fragment(html).at_css("[id]")["id"])
  end

  test "prefixes only links to footnotes" do
    html = Markdown::Parse.(
      %(<a href="#fn-1">a</a><a href="#site-header">b</a><a href="https://example.com/#fn-1">c</a><a href="#fnref-x y">d</a>),
      strict: true
    )

    assert_match %r{<a href="#user-content-\h{8}-fn-1">a</a>}, html
    assert_includes html, %(<a href="#site-header">b</a>)
    assert_includes html, %(<a href="https://example.com/#fn-1" rel="nofollow">c</a>)
    assert_includes html, %(<a href="#fnref-x%20y">d</a>)
  end

  test "keeps a time's date and date-time" do
    assert_includes Markdown::ParseForForum.(%(<time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time>)),
      %(<time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time>)
    assert_includes Markdown::ParseForForum.(%(<time datetime="2026-12-02">2 Dec 2026</time>)),
      %(<time datetime="2026-12-02">2 Dec 2026</time>)
    assert_includes Markdown::ParseForForum.(%(<time datetime="2026-12-02T19:00:00+09:00">x</time>)),
      %(<time datetime="2026-12-02T19:00:00+09:00">x</time>)
  end

  [
    "next tuesday", "2026-02-30", "2026-13-01", "2026-12-02T25:00:00Z", "2026-12-02T10:00:00",
    "javascript:alert(1)", " 2026-12-02"
  ].each do |value|
    test "strips the datetime #{value.inspect}" do
      html = Markdown::ParseForForum.(%(<time datetime="#{value}">x</time>))

      assert_includes html, "<time>x</time>"
    end
  end

  test "strips a datetime that isn't on a time" do
    html = Markdown::ParseForForum.(%(<span datetime="2026-12-02">x</span>))

    refute_includes html, "datetime"
  end

  test "leaves video links as links" do
    %w[
      https://player.vimeo.com/video/12345
      https://www.youtube.com/embed/abc
      https://www.youtube.com/watch?v=abc
      https://www.loom.com/share/abc
    ].each do |url|
      html = Markdown::ParseForForum.("[video](#{url})")

      refute_match(/<iframe|<script|style=/, html)
      assert_includes html, %(href="#{url}")
    end
  end

  test "leaves unclosed [math] as text" do
    html = Markdown::ParseForForum.("[math]x\n\n[math]y")

    assert_includes html, "<p>[math]x</p>"
    assert_includes html, "<p>[math]y</p>"
  end

  test "turns shortcodes into emoji and track icons outside code" do
    track = create :track, slug: "ruby", title: "Ruby"

    html = Markdown::ParseForForum.("Ship it :rocket: in :lang-ruby: and `:rocket:`\n\n```\n:tada:\n```")

    assert_includes html, "Ship it 🚀 in "
    assert_includes html, %(<img src="#{track.icon_url}" alt="Ruby" title="Ruby" class="lang-icon">)
    assert_includes html, "<code>:rocket:</code>"
    assert_includes html, ":tada:"
  end

  test "leaves shortcodes in links' addresses alone" do
    html = Markdown::ParseForForum.("[go :rocket:](https://example.com/:rocket:)")

    assert_includes html, %(href="https://example.com/:rocket:")
    assert_includes html, "go 🚀"
  end

  test "links bare URLs, leaving trailing punctuation out" do
    html = Markdown::ParseForForum.(
      "anyway: https://exercism.org/tracks/bash/exercises/game-of-life/solutions/k8s3dnih9. " \
      "See www.example.com/a, and (https://example.com/b)."
    )

    assert_includes html, %(<a href="https://exercism.org/tracks/bash/exercises/game-of-life/solutions/k8s3dnih9" rel="nofollow">https://exercism.org/tracks/bash/exercises/game-of-life/solutions/k8s3dnih9</a>.)
    assert_includes html, %(href="http://www.example.com/a")
    assert_includes html, %(href="https://example.com/b")
    assert_includes html, "</a>)."
  end

  test "does not link bare URLs in code" do
    html = Markdown::ParseForForum.("`https://example.com/a`\n\n```\nhttps://example.com/b\n```")

    refute_includes html, "<a "
  end

  test "does not autolink disallowed protocols" do
    html = Markdown::ParseForForum.("javascript:alert(1) and data:text/html,hi")

    refute_includes html, "<a "
  end
end
