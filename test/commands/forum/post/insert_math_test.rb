require "test_helper"

class Forum::Post::InsertMathTest < ActiveSupport::TestCase
  test "renders inline math as code marked as math" do
    assert_equal %(<p>Area is <code data-math="inline">\\pi r_1 * r_2</code> here.</p>\n),
      Forum::Post::RenderMarkdown.("Area is [math]\\pi r_1 * r_2[/math] here.")
  end

  test "renders math that is a paragraph on its own as display math" do
    assert_equal %(<pre data-math="display">a \\\\ b &lt; c &amp; d</pre>\n),
      Forum::Post::RenderMarkdown.("[math]\na \\\\ b < c & d\n[/math]")
  end

  test "renders math in a list item, a link and a heading as inline math" do
    html = Forum::Post::RenderMarkdown.("- [math]x[/math]\n\n## Why [math]y[/math]\n\n[[math]z[/math]](https://example.com)")

    assert_includes html, %(<li><code data-math="inline">x</code></li>)
    assert_includes html, %(<h3>Why <code data-math="inline">y</code></h3>)
    assert_includes html, %(<code data-math="inline">z</code></a>)
  end

  test "puts the source back in an attribute" do
    html = Forum::Post::RenderMarkdown.("[link](https://example.com/[math]a[/math]) ![[math]b[/math]](/x.png)")

    assert_includes html, 'href="https://example.com/[math]a[/math]"'
    assert_includes html, 'alt="[math]b[/math]"'
  end

  test "removes data-math that a post writes itself" do
    html = Forum::Post::RenderMarkdown.(%(<pre data-math="display">x</pre> <code data-math="inline">y</code>))

    refute_includes html, "data-math"
  end

  test "leaves the HTML alone when there is no math" do
    assert_equal "<p>Hi</p>", Forum::Post::InsertMath.("<p>Hi</p>", {})
  end
end
