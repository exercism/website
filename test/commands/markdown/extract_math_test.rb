require "test_helper"

class Markdown::ExtractMathTest < ActiveSupport::TestCase
  test "swaps each expression for a token" do
    markdown, expressions = Markdown::ExtractMath.("So [math] a_1 * b_1 [/math] and [MATH]\n\\frac{1}{2}\n[/math].")

    assert_equal 2, expressions.size
    assert_equal ["a_1 * b_1", "\\frac{1}{2}"], expressions.values.map(&:source)
    assert_equal ["[math] a_1 * b_1 [/math]", "[MATH]\n\\frac{1}{2}\n[/math]"], expressions.values.map(&:written)
    assert(expressions.values.all?(&:drawn?))
    assert_equal "So #{expressions.keys.first} and #{expressions.keys.last}.", markdown
  end

  test "gives each render its own tokens" do
    first = Markdown::ExtractMath.("[math]x[/math]").last.keys.first
    second = Markdown::ExtractMath.("[math]x[/math]").last.keys.first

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

    result, expressions = Markdown::ExtractMath.(markdown)

    assert_equal ["f"], expressions.values.map(&:source)
    assert_equal markdown.sub("[math]f[/math]", expressions.keys.first), result
  end

  test "leaves empty, escaped and unclosed math, and math across a blank line" do
    markdown = "[math] [/math] \\[math]x[/math] [math]y\n\nz[/math] [math]w"

    assert_equal [markdown, {}], Markdown::ExtractMath.(markdown)
  end

  test "takes an expression up to the first [/math] in its paragraph" do
    markdown, expressions = Markdown::ExtractMath.("[math]a [math]b[/math] and [math]c\n\n[math]d[/math]")

    assert_equal ["a [math]b", "d"], expressions.values.map(&:source)
    assert_equal "#{expressions.keys.first} and [math]c\n\n#{expressions.keys.last}", markdown
  end

  test "draws only the first expressions up to the limit" do
    markdown = (1..(Markdown::ExtractMath::MAX_EXPRESSIONS + 2)).map { |i| "[math]x_#{i}[/math]" }.join(" ")

    _, expressions = Markdown::ExtractMath.(markdown)

    assert_equal ([true] * Markdown::ExtractMath::MAX_EXPRESSIONS) + [false, false], expressions.values.map(&:drawn?)
  end

  test "doesn't draw a long expression, and it doesn't count towards the limit" do
    long = "x" * (Markdown::ExtractMath::MAX_LENGTH + 1)
    longest = "y" * Markdown::ExtractMath::MAX_LENGTH

    _, expressions = Markdown::ExtractMath.("[math]#{long}[/math] [math]#{longest}[/math]")

    assert_equal [false, true], expressions.values.map(&:drawn?)
  end

  test "doesn't draw an expression that defines a macro" do
    sources = ['\def\a{x}\a', '\gdef\a#1{#1#1}', '\newcommand{\a}{x}', '\let\a=\b', '\global\long\def\a{x}']
    _, expressions = Markdown::ExtractMath.(sources.map { |source| "[math]#{source}[/math]" }.join(" "))

    assert_equal 5, expressions.size
    assert(expressions.values.none?(&:drawn?))
  end

  test "draws commands that start like a macro definition" do
    _, expressions = Markdown::ExtractMath.('[math]\left( \leq \longrightarrow \deg \right)[/math]')

    assert expressions.values.first.drawn?
  end

  # A regex that looked for a [/math] after every [math] took seconds on these.
  test "takes linear time on text with many unclosed [math]" do
    unclosed = "[math]#{'x' * 14}\n\n" * 5_000
    closed_at_end = ["[math]#{'x ' * 7}" * 5_000, "[math]y[/math]"].join("\n\n")

    [unclosed, closed_at_end].each do |markdown|
      time = Benchmark.realtime { Markdown::ExtractMath.(markdown) }

      assert_operator time, :<, 0.5
    end
  end

  test "takes linear time with many expressions and code spans" do
    markdown = "`[math]a[/math]` [math]b[/math] " * 3_000

    time = Benchmark.realtime { Markdown::ExtractMath.(markdown) }

    assert_operator time, :<, 1
  end
end
