# The start of a post as plain text, for search results and the thread's answer
# box. Spoilers, collapsed details and code blocks are left out, so that an
# excerpt never gives away a hidden answer.
class Forum::Post::Excerpt
  include Mandate

  LENGTH = 240

  initialize_with :post

  def call
    fragment = Loofah.fragment(post.content_html.to_s)
    fragment.css("details, pre, .spoiler").each(&:remove)
    fragment.text(encode_special_chars: false).squish.truncate(LENGTH, separator: " ")
  end
end
