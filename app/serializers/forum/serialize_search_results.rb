# Each result is a thread, with the post that best matched the query and a
# plain-text excerpt from it.
class Forum::SerializeSearchResults
  include Mandate

  initialize_with :threads, :matches

  def call
    threads.map do |thread|
      post = matches[thread.id]
      {
        thread: Forum::SerializeThreadSummary.(thread),
        post: post && {
          id: post.id,
          number: post.number,
          excerpt: excerpt(post)
        }
      }
    end
  end

  private
  # Spoilers and code blocks are left out, so that an excerpt never gives
  # away a hidden answer.
  def excerpt(post)
    fragment = Loofah.fragment(post.content_html.to_s)
    fragment.css("details, pre").each(&:remove)
    fragment.text(encode_special_chars: false).squish.truncate(EXCERPT_LENGTH, separator: " ")
  end

  EXCERPT_LENGTH = 240
  private_constant :EXCERPT_LENGTH
end
