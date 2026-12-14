# Gives the byte ranges of the code spans, code blocks and raw HTML blocks in
# some markdown, in order. Markdown shows these as they are written, so the
# steps that change markdown before it renders (Markdown::ExtractMath and
# Markdown::SeparateSpoilerMarkers) leave them alone. The ranges don't overlap,
# so a binary search finds the one around an offset.
class Markdown::RetrieveCodeRanges
  include Mandate

  initialize_with :markdown

  def call
    ranges = []
    Markdown::ParseDoc.(markdown).walk do |node|
      next unless CODE_NODES.include?(node.type)

      position = node.source_position
      ranges << (byte_offset(position[:start_line], position[:start_column])..byte_offset(position[:end_line], position[:end_column]))
    end
    ranges.sort_by(&:begin)
  end

  private
  def byte_offset(line, column) = line_starts.fetch(line - 1, markdown.bytesize) + column - 1

  memoize
  def line_starts
    starts = [0]
    markdown.each_line { |line| starts << (starts.last + line.bytesize) }
    starts
  end

  CODE_NODES = %i[code code_block html_block].freeze
  private_constant :CODE_NODES
end
