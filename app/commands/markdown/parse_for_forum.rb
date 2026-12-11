# Renders a forum post's markdown to the HTML stored in content_html. The
# composer's preview uses this too, so it matches the saved post. It adds
# @mentions, emoji and track shortcodes (see Markdown::RenderShortcodes),
# [math] (see Markdown::ExtractMath) and other sites' images as links, until
# they are copied (see Forum::Post::CopyRemoteImages).
class Markdown::ParseForForum
  include Mandate

  initialize_with :markdown

  # Posts are written by anyone, so their links get rel="nofollow".
  PARSE_OPTIONS = { strict: true, strip_h1: false, lower_heading_levels_by: 1, nofollow_links: true, heading_ids: false,
                    autolink: true }.freeze

  def call
    text, expressions = Markdown::ExtractMath.(markdown.to_s)
    html = Markdown::Parse.(text, **PARSE_OPTIONS)
    html = Forum::Post::RenderMentions.(Markdown::LinkRemoteImages.(html))
    # After the images are linked, so the track icons stay images.
    html = Markdown::RenderShortcodes.(html)
    Markdown::InsertMath.(html, expressions)
  end
end
