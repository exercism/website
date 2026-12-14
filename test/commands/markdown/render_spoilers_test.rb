require "test_helper"

class Markdown::RenderSpoilersTest < ActiveSupport::TestCase
  ATTRIBUTES = %(class="spoiler" role="button" tabindex="0").freeze

  test "an inline spoiler" do
    assert_equal "<p>The answer is <span #{ATTRIBUTES}>42</span>.</p>",
      render("The answer is [spoiler]42[/spoiler].")
  end

  test "an inline spoiler keeps its formatting" do
    assert_equal "<p><span #{ATTRIBUTES}>use <code>map</code> and <strong>then</strong></span></p>",
      render("[spoiler]use `map` and **then**[/spoiler]")
  end

  test "the markers ignore case" do
    assert_equal "<p><span #{ATTRIBUTES}>x</span></p>", render("[SPOILER]x[/Spoiler]")
  end

  test "a block spoiler around a code block" do
    html = render("[spoiler]\n```ruby\nputs 42\n```\n[/spoiler]")

    assert_equal %(<div #{ATTRIBUTES}><pre><code class="language-ruby">puts 42\n</code></pre></div>), html.gsub(/>\s+</, "><")
  end

  test "a block spoiler around several paragraphs keeps the text around it" do
    html = render("Before\n[spoiler]\nOne\n\nTwo\n[/spoiler]\nAfter")

    assert_equal "<p>Before</p><div #{ATTRIBUTES}><p>One</p><p>Two</p></div><p>After</p>", html.gsub(/>\s+</, "><")
  end

  test "markers on lines of their own make a block spoiler" do
    assert_equal "<div #{ATTRIBUTES}><p>One</p></div>", render("[spoiler]\nOne\n[/spoiler]").gsub(/>\s+</, "><")
  end

  test "a block spoiler in a quote" do
    assert_equal "<blockquote><div #{ATTRIBUTES}><p>x</p><p>y</p></div></blockquote>",
      render("> [spoiler]\n> x\n>\n> y\n> [/spoiler]").gsub(/>\s+</, "><")
  end

  test "markers pair only within the same element" do
    assert_equal "<p><em>a [spoiler]b</em> c[/spoiler]</p>", render("*a [spoiler]b* c[/spoiler]")
  end

  test "an opening marker at the end of a line of text starts a block spoiler" do
    assert_equal "<p>Hello</p><div #{ATTRIBUTES}><p>foo</p></div>", render("Hello [spoiler]\n\nfoo\n\n[/spoiler]").gsub(/>\s+</, "><")
  end

  test "a closing marker at the start of a line of text ends a block spoiler" do
    html = render("[spoiler]\n```ruby\nputs 42\n```\n[/spoiler] more text")

    assert_equal %(<div #{ATTRIBUTES}><pre><code class="language-ruby">puts 42\n</code></pre></div><p>more text</p>),
      html.gsub(/>\s+</, "><")
  end

  test "a spoiler inside a spoiler" do
    html = render("[spoiler]\nOuter [spoiler]inner[/spoiler]\n\nMore\n[/spoiler]")

    assert_equal "<div #{ATTRIBUTES}><p>Outer <span #{ATTRIBUTES}>inner</span></p><p>More</p></div>",
      html.gsub(/>\s+</, "><")
  end

  test "a spoiler in a quote" do
    assert_equal "<blockquote><p><span #{ATTRIBUTES}>x</span></p></blockquote>",
      render("> [spoiler]x[/spoiler]").gsub(/>\s+</, "><")
  end

  test "markers in code stay as written" do
    assert_equal "<p><code>[spoiler]x[/spoiler]</code></p>", render("`[spoiler]x[/spoiler]`")
    assert_includes render("```\n[spoiler]x[/spoiler]\n```"), "[spoiler]x[/spoiler]"
    assert_equal %(<pre><code class="language-plain">[spoiler]\n</code></pre>), render("```\n[spoiler]\n```")
  end

  test "a marker without a partner stays as text" do
    assert_equal "<p>[spoiler] alone</p>", render("[spoiler] alone")
    assert_equal "<p>a [/spoiler] b</p>", render("a [/spoiler] b")
    assert_equal "<p>[spoiler] <span #{ATTRIBUTES}> x </span></p>", render("[spoiler] [spoiler] x [/spoiler]")
    assert_equal "<p>Before\n[SPOILER]\nAfter</p>", render("Before\n[SPOILER]\nAfter")
  end

  test "markers that pair within a paragraph make an inline spoiler" do
    assert_equal "<p>Guess\n<span #{ATTRIBUTES}>a C\n</span></p>", render("Guess\n[spoiler]a C\n[/spoiler]")
    assert_equal "<p>Code: <span #{ATTRIBUTES}>\nputs 42</span></p>", render("Code: [spoiler]\nputs 42[/spoiler]")
  end

  test "a spoiler around a code block closed at the end of its last line" do
    html = render("[spoiler]\n```\nputs 42```\n[/spoiler]\nAfter")

    assert_equal %(<div #{ATTRIBUTES}><pre><code class="language-plain">puts 42\n</code></pre></div><p>After</p>),
      html.gsub(/>\s+</, "><")
  end

  test "a spoiler's closing marker ends a code block left open" do
    html = render("[spoiler]\n```\nputs 42\n[/spoiler]\nAfter")

    assert_equal %(<div #{ATTRIBUTES}><pre><code class="language-plain">puts 42\n</code></pre></div><p>After</p>),
      html.gsub(/>\s+</, "><")
  end

  test "the markdown after an ended code block is read again" do
    html = render("[spoiler]\n```\na\n[/spoiler]\n```\nb\n```")

    code = ->(text) { %(<pre><code class="language-plain">#{text}\n</code></pre>) }
    assert_equal %(<div #{ATTRIBUTES}>#{code.('a')}</div>#{code.('b')}), html.gsub(/>\s+</, "><")
  end

  test "a spoiler's closing marker ends a code block in a quote" do
    html = render("> [spoiler]\n> ~~~~\n> a\n> [/spoiler]")

    assert_equal %(<blockquote><div #{ATTRIBUTES}><pre><code class="language-plain">a\n</code></pre></div></blockquote>),
      html.gsub(/>\s+</, "><")
  end

  test "a spoiler can hold a code block that shows the markers" do
    html = render("[spoiler]\n```\n[spoiler]\nx\n[/spoiler]\n```\n[/spoiler]")

    assert_equal %(<div #{ATTRIBUTES}><pre><code class="language-plain">[spoiler]\nx\n[/spoiler]\n</code></pre></div>),
      html.gsub(/>\s+</, "><")
  end

  test "a closing marker in a code block outside a spoiler stays in the code" do
    assert_equal %(<pre><code class="language-plain">[/spoiler]\n</code></pre>), render("```\n[/spoiler]\n```")
  end

  test "escaped markers stay as text" do
    assert_equal "<p>[spoiler]x[/spoiler]</p>", render("\\[spoiler]x\\[/spoiler]")
    assert_equal "<p>[spoiler]\nx\n[/spoiler]</p>", render("\\[spoiler]\nx\n\\[/spoiler]")
    assert_equal %(<pre><code class="language-plain">\\[spoiler]\n</code></pre>), render("```\n\\[spoiler]\n```")
  end

  test "an author can't make a spoiler with HTML" do
    assert_equal "<p><span>x</span></p>", render(%(<span class="spoiler" role="button">x</span>))
  end

  test "messages get spoilers too" do
    assert_equal "<p>The answer is <span #{ATTRIBUTES}>42</span>.</p>",
      Markdown::ParseForConversations.("The answer is [spoiler]42[/spoiler].").strip
  end

  test "html without markers is unchanged" do
    assert_equal "<p>hi</p>", Markdown::RenderSpoilers.("<p>hi</p>")
  end

  private
  def render(markdown) = Markdown::ParseForForum.(markdown).strip
end
