# Renders a post's markdown to the HTML stored in content_html. The composer's
# preview uses this too, so it matches the saved post. Images on other sites
# are links until they are copied (see Forum::Post::CopyRemoteImages). Each
# [math]...[/math] is taken out before the markdown is rendered and put back
# afterwards, so that markdown leaves its TeX alone (see
# Forum::Post::ExtractMath). Spoilers get their class and attributes after
# the scrub, which removes them from anything an author writes (see
# Forum::Post::RenderSpoilers).
class Forum::Post::RenderMarkdown
  include Mandate

  initialize_with :markdown

  # Posts are written by anyone, so their links get rel="nofollow", and video
  # links stay links, without the site's embedded players.
  MARKDOWN_OPTIONS = { strip_h1: false, lower_heading_levels_by: 1, nofollow_links: true, heading_ids: false, embeds: false }.freeze

  def call
    text, expressions = Forum::Post::ExtractMath.(markdown.to_s)
    html = Markdown::Parse.(text, **MARKDOWN_OPTIONS)
    html = Forum::Post::RenderMentions.(Forum::Post::LinkRemoteImages.(Forum::Post::ScrubHTML.(html)))
    Forum::Post::RenderSpoilers.(Forum::Post::InsertMath.(html, expressions))
  end
end
