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

      Then it worked.
    MD

    result = Forum::SerializeSearchResults.([post.thread], { post.thread_id => post }).first

    assert_equal post.thread_id, result[:thread][:id]
    assert_equal({ id: post.id, number: 1, excerpt: 'I tried "this": Then it worked.' }, result[:post])
  end
end
