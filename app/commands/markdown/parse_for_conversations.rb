# Renders a private message's markdown to the HTML stored in content_html. The
# New conversation preview uses this too, so it matches the saved message.
# Messages get the same strict scrub, shortcodes, [math] (see
# Markdown::ExtractMath), other sites' images as links and link titles (see
# Markdown::ShowLinkTitles), [spoiler] (see Markdown::RenderSpoilers) and
# closed code blocks (see Markdown::CloseTrailingFences) as forum posts,
# without @mentions.
class Markdown::ParseForConversations
  include Mandate

  initialize_with :markdown

  PARSE_OPTIONS = { strict: true, strip_h1: false, lower_heading_levels_by: 2, nofollow_links: true, heading_ids: false,
                    autolink: true }.freeze

  def call
    text, expressions = Markdown::ExtractMath.(Markdown::CloseTrailingFences.(markdown.to_s))
    html = Markdown::Parse.(Markdown::SeparateSpoilerMarkers.(text), **PARSE_OPTIONS)
    html = Markdown::RenderShortcodes.(Markdown::LinkRemoteImages.(html))
    # Link titles go in last, so a title never turns into a spoiler.
    Markdown::ShowLinkTitles.(Markdown::RenderSpoilers.(Markdown::InsertMath.(html, expressions)))
  end
end
