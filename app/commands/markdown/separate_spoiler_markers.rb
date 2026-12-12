# Runs before a post's or message's markdown renders, and gives each [spoiler]
# or [/spoiler] on a line of its own a block of its own. Markdown would
# otherwise join the marker to the paragraph around it, so in
#
#   Before
#   [spoiler]
#   One
#
# the marker would end up in the middle of "<p>Before [spoiler] One</p>".
# Each such marker becomes a heading that holds BLOCK and the marker, because
# a heading always ends the paragraph before it. Markdown::RenderSpoilers
# turns the headings into the spoiler's <div> after the strict scrub.
#
# A [spoiler] at the end of a line of text, as in "Hello [spoiler]", and a
# [/spoiler] at the start of one, as in "[/spoiler] more text", move to a line
# of their own first. Discourse paired these with markers on lines of their
# own, and imported posts use them. Markers in code and raw HTML blocks stay
# as they are written.
class Markdown::SeparateSpoilerMarkers
  include Mandate

  BLOCK = "\u{E010}".freeze

  initialize_with :markdown

  def call
    return markdown unless markdown.match?(MARKER)

    offset = 0
    markdown.each_line.map do |line|
      offset += line.bytesize
      separate(line, offset - line.bytesize)
    end.join
  end

  private
  def separate(line, start)
    match = LINE.match(line)
    markers = %i[closing opening].select { |name| match[name] }
    return line if markers.empty? || markers.any? { |name| code?(start + match.byteoffset(name).first) }

    lines = [match[:closing] && heading(match[:closing]), match[:text].presence, match[:opening] && heading(match[:opening])]
    lines.compact.map { |text| "#{match[:prefix]}#{text}" }.join("\n") + match[:newline]
  end

  # The brackets are escaped, so a link definition named "spoiler" can't turn
  # the marker into a link.
  def heading(marker) = "## #{BLOCK}#{marker.gsub(/[\[\]]/) { |bracket| "\\#{bracket}" }}"

  def code?(offset) = code_ranges.bsearch { |range| range.end >= offset }&.cover?(offset)

  memoize
  def code_ranges = Markdown::RetrieveCodeRanges.(markdown)

  MARKER = %r{\[/?spoiler\]}i
  # The prefix keeps the line in its quote or list item.
  LINE = %r{
    \A(?<prefix>[ \t>]*)
    (?:(?<closing>\[/spoiler\])[ \t]*)?
    (?<text>.*?)
    (?:[ \t]*(?<opening>\[spoiler\]))?
    [ \t\r]*(?<newline>\n?)\z
  }ix
  private_constant :MARKER, :LINE
end
