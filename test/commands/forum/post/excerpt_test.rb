require "test_helper"

class Forum::Post::ExcerptTest < ActiveSupport::TestCase
  test "is the post's text, without spoilers or code blocks" do
    post = create :forum_post, content_markdown: <<~MARKDOWN
      Use a **mutex** around the balance.

      ```ruby
      @lock.synchronize { @balance += amount }
      ```

      <details><summary>The whole answer</summary>

      Here it is.

      </details>
    MARKDOWN

    assert_equal "Use a mutex around the balance.", Forum::Post::Excerpt.(post)
  end

  test "stops at a word" do
    post = create :forum_post, content_markdown: "word " * 100

    excerpt = Forum::Post::Excerpt.(post)

    assert_operator excerpt.length, :<=, Forum::Post::Excerpt::LENGTH
    assert excerpt.end_with?("word...")
  end
end
