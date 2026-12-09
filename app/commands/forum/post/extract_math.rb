# Takes each [math]...[/math] out of a post's markdown before it is rendered,
# and puts a token in its place. Markdown would otherwise turn the TeX's * and
# _ into emphasis and drop its backslashes. Forum::Post::InsertMath puts the
# expressions back into the HTML, marked as math, and the browser draws them
# with KaTeX (utils/forum/math.ts).
#
# Math in code, and in raw HTML blocks, stays as it is written, as markdown
# would leave it, and so does \[math]. An expression can't contain a blank
# line, because that ends a paragraph, and the composer's preview
# (utils/forum/render-preview.ts) finds math within a paragraph.
#
# Returns the markdown with the tokens, and a hash of each token's expression.
class Forum::Post::ExtractMath
  include Mandate

  initialize_with :markdown

  def call
    return [markdown, {}] unless markdown.match?(OPENING)

    [markdown.gsub(MATH) { extract(Regexp.last_match) }, expressions]
  end

  private
  def extract(match)
    source = match[1].strip
    return match[0] if source.empty? || protected?(match.byteoffset(0).first)

    "\u{E000}#{nonce}-#{expressions.size}\u{E001}".tap { |token| expressions[token] = source }
  end

  memoize
  def expressions = {}

  # The tokens can't be guessed, so a post can't write one itself.
  memoize
  def nonce = SecureRandom.hex(4)

  def protected?(offset)
    protected_ranges.any? { |range| range.cover?(offset) }
  end

  # The byte ranges of the code and raw HTML blocks in the markdown.
  memoize
  def protected_ranges
    ranges = []
    Markdown::ParseDoc.(markdown).walk do |node|
      next unless PROTECTED_NODES.include?(node.type)

      position = node.source_position
      ranges << (byte_offset(position[:start_line], position[:start_column])..byte_offset(position[:end_line], position[:end_column]))
    end
    ranges
  end

  def byte_offset(line, column) = line_starts.fetch(line - 1, markdown.bytesize) + column - 1

  memoize
  def line_starts
    starts = [0]
    markdown.each_line { |line| starts << (starts.last + line.bytesize) }
    starts
  end

  OPENING = /\[math\]/i
  MATH = %r{(?<!\\)\[math\]((?:(?!\n[ \t]*\n).)*?)\[/math\]}im
  PROTECTED_NODES = %i[code code_block html_block].freeze
  private_constant :OPENING, :MATH, :PROTECTED_NODES
end
