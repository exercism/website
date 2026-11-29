# Renders a post's markdown to the HTML stored in content_html. The composer's
# preview uses this too, so it matches the saved post.
class Forum::Post::RenderMarkdown
  include Mandate

  initialize_with :markdown

  # Posts are written by anyone, so their links get rel="nofollow".
  MARKDOWN_OPTIONS = { strip_h1: false, lower_heading_levels_by: 1, nofollow_links: true }.freeze

  def call
    html = Markdown::Parse.(markdown.to_s, **MARKDOWN_OPTIONS)
    Forum::Post::RenderMentions.(html)
  end
end
