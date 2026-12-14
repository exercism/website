# Renders a forum post's markdown to the HTML stored in content_html. The
# composer's preview uses this too, so it matches the saved post. It adds
# @mentions, emoji and track shortcodes (see Markdown::RenderShortcodes),
# [math] (see Markdown::ExtractMath), other sites' images as links, until
# they are copied (see Forum::Post::CopyRemoteImages), the titles of the pages
# that bare links point to (see Markdown::ShowLinkTitles), and [spoiler] (see
# Markdown::RenderSpoilers). It closes code blocks left open at a line that
# ends in a fence (see Markdown::CloseTrailingFences).
class Markdown::ParseForForum
  include Mandate

  initialize_with :markdown

  # Posts are written by anyone, so their links get rel="nofollow".
  PARSE_OPTIONS = { strict: true, strip_h1: false, lower_heading_levels_by: 1, nofollow_links: true, heading_ids: false,
                    autolink: true }.freeze

  def call
    text, expressions = Markdown::ExtractMath.(Markdown::CloseTrailingFences.(markdown.to_s))
    html = Markdown::Parse.(Markdown::SeparateSpoilerMarkers.(text), **PARSE_OPTIONS)
    html = Forum::Post::RenderMentions.(Markdown::LinkRemoteImages.(html))
    # After the images are linked, so the track icons stay images.
    html = Markdown::RenderShortcodes.(html)
    # Link titles go in last, so a title never turns into a spoiler.
    Markdown::ShowLinkTitles.(Markdown::RenderSpoilers.(Markdown::InsertMath.(html, expressions)))
  end
end
