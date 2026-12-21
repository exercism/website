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
