# Runs before a post's or message's markdown renders, and gives each [spoiler]
# or [/spoiler] on a line of its own a block of its own. Markdown would
# otherwise join the marker to the paragraph around it, so in
#
#   Before
#   [spoiler]
#   One
#
# the marker would end up in the middle of "<p>Before [spoiler] One</p>".
# Each such line becomes a heading that holds BLOCK and the marker, because a
# heading always ends the paragraph before it. Markdown::RenderSpoilers turns
# the headings into the spoiler's <div> after the strict scrub. Markers in
# code and raw HTML blocks stay as they are written.
class Markdown::SeparateSpoilerMarkers
  include Mandate

  BLOCK = "\u{E010}".freeze

  initialize_with :markdown

  def call
    return markdown unless markdown.match?(MARKER_LINE)

    markdown.each_line.with_index(1).map do |line, number|
      next line if protected_lines.any? { |lines| lines.cover?(number) }

      # The brackets are escaped, so a link definition named "spoiler" can't
      # turn the marker into a link.
      line.sub(MARKER_LINE) { "#{Regexp.last_match(:prefix)}## #{BLOCK}\\[#{Regexp.last_match(:marker)}\\]" }
    end.join
  end

  private
  memoize
  def protected_lines
    ranges = []
    Markdown::ParseDoc.(markdown).walk do |node|
      next unless PROTECTED_NODES.include?(node.type)

      ranges << (node.source_position[:start_line]..node.source_position[:end_line])
    end
    ranges
  end

  # The prefix keeps the line in its quote or list item.
  MARKER_LINE = %r{^(?<prefix>[ \t>]*)\[(?<marker>/?spoiler)\][ \t\r]*$}i
  PROTECTED_NODES = %i[code code_block html_block].freeze
  private_constant :MARKER_LINE, :PROTECTED_NODES
end
