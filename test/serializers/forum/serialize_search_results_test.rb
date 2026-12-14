require "test_helper"

class Forum::SerializeSearchResultsTest < ActiveSupport::TestCase
  test "excerpts leave out spoilers and code" do
    post = create :forum_post, content_markdown: <<~MD
      I tried "this":

      ```ruby
      puts 1
      ```

      <details><summary>Answer</summary>

      The secret

      </details>

      Then it worked, [spoiler]with map[/spoiler].

      [spoiler]
      The other secret
      [/spoiler]
    MD

    result = Forum::SerializeSearchResults.([post.thread], { post.thread_id => post }).first

    assert_equal post.thread_id, result[:thread][:id]
    assert_equal({ id: post.id, number: 1, excerpt: 'I tried "this": Then it worked, .' }, result[:post])
  end

  test "excerpts leave out display math, as they do code, and show inline math as its TeX" do
    post = create :forum_post, content_markdown: <<~'MD'
      The area is [math]\pi r^2[/math]:

      [math]
      \int_0^r 2 \pi t \, dt
      [/math]

      So there.
    MD

    result = Forum::SerializeSearchResults.([post.thread], { post.thread_id => post }).first

    assert_equal 'The area is \pi r^2: So there.', result[:post][:excerpt]
  end
end
