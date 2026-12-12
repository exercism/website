# Runs before a post's or message's markdown renders, and gives each pair of
# [spoiler] and [/spoiler] on lines of their own a block of their own.
# Markdown would otherwise join a marker to the paragraph around it, so in
#
#   Before
#   [spoiler]
#   One
#   [/spoiler]
#
# the marker would end up in the middle of "<p>Before [spoiler] One</p>".
# Each such marker becomes a heading that holds BLOCK and the marker, because
# a heading always ends the paragraph before it. Markdown::RenderSpoilers
# turns the headings into the spoiler's <div> after the strict scrub.
#
# A [spoiler] at the end of a line of text, as in "Hello [spoiler]", and a
# [/spoiler] at the start of one, as in "[/spoiler] more text", move to a line
# of their own first. Discourse paired these with markers on lines of their
# own, and imported posts use them. A marker without a partner on a line of
# its own stays in its paragraph, so "[spoiler]A\n[/spoiler]" is one paragraph
# with an inline spoiler, as it was on Discourse. Markers in code and raw HTML
# blocks stay as they are written.
#
# An escaped marker, as in "\[spoiler]", gets ESCAPED after its bracket, so it
# stays as text. Markdown::RenderSpoilers takes ESCAPED out again.
class Markdown::SeparateSpoilerMarkers
  include Mandate

  BLOCK = "\u{E010}".freeze
  ESCAPED = "\u{E011}".freeze

  initialize_with :markdown

  def call
    return markdown unless markdown.match?(MARKER)

    lines.each_index.map { |index| separate(index) }.join
  end

  private
  def separate(index)
    line = lines[index]
    closing, opening = %i[closing opening].map { |name| paired_markers.include?([index, name]) }
    return line.text unless closing || opening

    match = line.match
    text = line.text[(closing ? match.end(:closing) : match.end(:prefix))...(opening ? match.begin(:opening) : match.begin(:newline))]
    parts = [(heading(match[:closing]) if closing), text.strip.presence, (heading(match[:opening]) if opening)]
    parts.compact.map { |part| "#{match[:prefix]}#{part}" }.join("\n") + match[:newline]
  end

  # The brackets are escaped, so a link definition named "spoiler" can't turn
  # the marker into a link.
  def heading(marker) = "## #{BLOCK}#{marker.gsub(/[\[\]]/) { |bracket| "\\#{bracket}" }}"

  # Pairs each [/spoiler] with the nearest open [spoiler] before it, as
  # Discourse did.
  memoize
  def paired_markers
    open = []
    lines.each_with_index.with_object(Set.new) do |(line, index), paired|
      %i[closing opening].select { |name| line.match[name] }.each do |name|
        next if code?(line.start + line.match.byteoffset(name).first)

        if name == :opening
          open << [index, name]
        elsif open.any?
          paired << open.pop << [index, name]
        end
      end
    end
  end

  def code?(offset) = code_ranges.bsearch { |range| range.end >= offset }&.cover?(offset)

  memoize
  def code_ranges = Markdown::RetrieveCodeRanges.(source)

  memoize
  def source = markdown.gsub(ESCAPED_MARKER, "\\0#{ESCAPED}")

  memoize
  def lines
    start = 0
    source.each_line.map do |text|
      start += text.bytesize
      Line.new(text, start - text.bytesize, LINE.match(text))
    end
  end

  Line = Struct.new(:text, :start, :match)
  MARKER = %r{\[/?spoiler\]}i
  ESCAPED_MARKER = %r{(?<!\\)\\\[(?=/?spoiler\])}i
  # The prefix keeps the line in its quote or list item.
  LINE = %r{
    \A(?<prefix>[ \t>]*)
    (?:(?<closing>\[/spoiler\])[ \t]*)?
    .*?
    (?:[ \t]*(?<opening>\[spoiler\]))?
    [ \t\r]*(?<newline>\n?)\z
  }ix
  private_constant :Line, :MARKER, :ESCAPED_MARKER, :LINE
end
