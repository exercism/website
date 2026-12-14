require "test_helper"

class Markdown::CloseTrailingFencesTest < ActiveSupport::TestCase
  test "a fence at the end of a line of code closes a code block left open" do
    assert_equal "```\nputs 42\n```\nAfter", Markdown::CloseTrailingFences.("```\nputs 42```\nAfter")
    assert_equal "```ruby\nend //\n```\n", Markdown::CloseTrailingFences.("```ruby\nend //```  \n")
  end

  test "the first line ending in a fence closes the block" do
    assert_equal "```\na\n```\nb```\n", Markdown::CloseTrailingFences.("```\na```\nb```\n")
  end

  test "each code block left open is closed" do
    assert_equal "````\na\n````\n\n```\nb\n```\n", Markdown::CloseTrailingFences.("````\na````\n\n```\nb```\n")
  end

  test "a code block closed on a line of its own is left alone" do
    markdown = "```\nx = ```\n```\n"
    assert_equal markdown, Markdown::CloseTrailingFences.(markdown)
  end

  test "the fence must be as long as the opening fence" do
    markdown = "````\na```\n"
    assert_equal markdown, Markdown::CloseTrailingFences.(markdown)
  end

  test "the closing fence stays in its quote or list item" do
    assert_equal "> ```\n> a\n> ```\n", Markdown::CloseTrailingFences.("> ```\n> a```\n")
    assert_equal "- ```\n  a\n  ```\n", Markdown::CloseTrailingFences.("- ```\n  a```\n")
  end

  test "code spans and text are left alone" do
    ["Use ```a``` here", "Some text```", "Use ```a\nb``` here", "x ```a\nb```"].each do |markdown|
      assert_equal markdown, Markdown::CloseTrailingFences.(markdown)
    end
  end

  test "forum posts show the code block closed" do
    assert_equal %(<pre><code class="language-plain">puts 42\n</code></pre>\n<p>After</p>),
      Markdown::ParseForForum.("```\nputs 42```\nAfter").strip
  end
end
