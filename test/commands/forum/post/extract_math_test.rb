require "test_helper"

class Forum::Post::ExtractMathTest < ActiveSupport::TestCase
  test "swaps each expression for a token" do
    markdown, expressions = Forum::Post::ExtractMath.("So [math] a_1 * b_1 [/math] and [MATH]\n\\frac{1}{2}\n[/math].")

    assert_equal 2, expressions.size
    assert_equal ["a_1 * b_1", "\\frac{1}{2}"], expressions.values
    assert_equal "So #{expressions.keys.first} and #{expressions.keys.last}.", markdown
  end

  test "gives each render its own tokens" do
    first = Forum::Post::ExtractMath.("[math]x[/math]").last.keys.first
    second = Forum::Post::ExtractMath.("[math]x[/math]").last.keys.first

    refute_equal first, second
  end

  test "leaves math in code and raw HTML blocks as it is" do
    markdown = <<~MD
      Code `[math]a[/math]` and ``[math]b[/math]``

      ```
      [math]c[/math]
      ```

          [math]d[/math]

      <div>
      [math]e[/math]
      </div>

      é [math]f[/math]
    MD

    result, expressions = Forum::Post::ExtractMath.(markdown)

    assert_equal ["f"], expressions.values
    assert_equal markdown.sub("[math]f[/math]", expressions.keys.first), result
  end

  test "leaves empty, escaped and unclosed math, and math across a blank line" do
    markdown = "[math] [/math] \\[math]x[/math] [math]y\n\nz[/math] [math]w"

    assert_equal [markdown, {}], Forum::Post::ExtractMath.(markdown)
  end
end
