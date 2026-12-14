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
# Discourse ended a spoiler at its [/spoiler] even inside a code block, and
# many imported posts never close the code block in their spoiler. When a
# spoiler's [/spoiler] is in a fenced code block, a closing fence goes in
# before it, and the markdown is read again, because ending the block early
# changes what is code after it.
#
# An escaped marker, as in "\[spoiler]", gets ESCAPED after its bracket, so it
# stays as text. Markdown::RenderSpoilers takes ESCAPED out again.
class Markdown::SeparateSpoilerMarkers
  include Mandate

  BLOCK = "\u{E010}".freeze
  ESCAPED = "\u{E011}".freeze

  # Each code block ended means reading the markdown again, so a post can end
  # only a few.
  initialize_with :markdown, code_blocks_to_end: 10

  def call
    return markdown unless markdown.match?(MARKER)

    closing = paired_markers.find { |index, name| name == :closing && code_range(offset(index, name)) }
    if closing && code_blocks_to_end.positive?
      return self.class.(end_code_block(lines[closing.first]), code_blocks_to_end: code_blocks_to_end - 1)
    end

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
  # Discourse did. A [spoiler] in code doesn't start a spoiler, but a
  # [/spoiler] in a fenced code block can end one. Inside a spoiler, a
  # [spoiler] in code still takes the next [/spoiler], so a spoiler can hold a
  # code block that shows the markers.
  memoize
  def paired_markers
    open = []
    lines.each_with_index.with_object(Set.new) do |(line, index), paired|
      %i[closing opening].select { |name| line.match[name] }.each do |name|
        range = code_range(offset(index, name))
        if name == :opening
          open << (range ? nil : [index, name]) if range.nil? || open.any?
        elsif open.any? && (range.nil? || source.byteslice(range.begin, 3).match?(FENCE))
          opening = open.pop
          paired << opening << [index, name] if opening
        end
      end
    end
  end

  # Puts a closing fence before the line, the same as the code block's opening
  # fence. It keeps the opening fence's quote markers, and its list markers
  # become spaces, so it stays in the same quote or list item.
  def end_code_block(line)
    range = code_range(line.start)
    fence_line_start = (source.byterindex("\n", range.begin) || -1) + 1
    prefix = source.byteslice(fence_line_start, range.begin - fence_line_start).gsub(/[^>\t]/, " ")
    fence = source.byteslice(range.begin, range.size)[FENCE]
    source.byteslice(0, line.start) + "#{prefix}#{fence}\n" + source.byteslice(line.start..)
  end

  def offset(index, name) = lines[index].start + lines[index].match.byteoffset(name).first

  def code_range(offset) = code_ranges.bsearch { |range| range.end >= offset }&.then { |range| range if range.cover?(offset) }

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
  FENCE = /\A(?:`{3,}|~{3,})/
  # The prefix keeps the line in its quote or list item.
  LINE = %r{
    \A(?<prefix>[ \t>]*)
    (?:(?<closing>\[/spoiler\])[ \t]*)?
    .*?
    (?:[ \t]*(?<opening>\[spoiler\]))?
    [ \t\r]*(?<newline>\n?)\z
  }ix
  private_constant :Line, :MARKER, :ESCAPED_MARKER, :FENCE, :LINE
end
