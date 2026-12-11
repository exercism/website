require "test_helper"

class Markdown::InsertMathTest < ActiveSupport::TestCase
  test "renders inline math as code marked as math" do
    assert_equal %(<p>Area is <code data-math="inline">\\pi r_1 * r_2</code> here.</p>\n),
      Markdown::ParseForForum.("Area is [math]\\pi r_1 * r_2[/math] here.")
  end

  test "renders math that is a paragraph on its own as display math" do
    assert_equal %(<pre data-math="display">a \\\\ b &lt; c &amp; d</pre>\n),
      Markdown::ParseForForum.("[math]\na \\\\ b < c & d\n[/math]")
  end

  test "renders math in a list item, a link and a heading as inline math" do
    html = Markdown::ParseForForum.("- [math]x[/math]\n\n## Why [math]y[/math]\n\n[[math]z[/math]](https://example.com)")

    assert_includes html, %(<li><code data-math="inline">x</code></li>)
    assert_includes html, %(<h3>Why <code data-math="inline">y</code></h3>)
    assert_includes html, %(<code data-math="inline">z</code></a>)
  end

  test "puts the source back in an attribute" do
    html = Markdown::ParseForForum.("[link](https://example.com/[math]a[/math]) ![[math]b[/math]](/x.png)")

    assert_includes html, 'href="https://example.com/[math]a[/math]"'
    assert_includes html, 'alt="[math]b[/math]"'
  end

  test "removes data-math that a post writes itself" do
    html = Markdown::ParseForForum.(%(<pre data-math="display">x</pre> <code data-math="inline">y</code>))

    refute_includes html, "data-math"
  end

  test "shows math that isn't drawn as its TeX in inline code" do
    long = "x_1 * " * 100
    html = Markdown::ParseForForum.("See [math]#{long}[/math] and [math]\\def\\a{x}[/math]\n\n[MATH] #{long} [/math]")

    assert_includes html, "<p>See <code>#{long.strip}</code> and <code>\\def\\a{x}</code></p>"
    assert_includes html, "<p><code>#{long.strip}</code></p>"
    refute_includes html, "data-math"
    refute_includes html, "[math]"
  end

  test "draws the first 20 expressions and shows the rest as code" do
    html = Markdown::ParseForForum.((1..22).map { |i| "[math]x_#{i}[/math]" }.join(" "))

    assert_equal 20, Nokogiri::HTML.fragment(html).css("[data-math]").size
    assert_includes html, "<code>x_21</code> <code>x_22</code>"
  end

  test "leaves the HTML alone when there is no math" do
    assert_equal "<p>Hi</p>", Markdown::InsertMath.("<p>Hi</p>", {})
  end
end
