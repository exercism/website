# Takes each [math]...[/math] out of markdown before it is rendered, and puts
# a token in its place. Markdown would otherwise turn the TeX's * and _ into
# emphasis and drop its backslashes. Markdown::InsertMath puts the expressions
# back into the HTML, and the browser draws them with KaTeX
# (utils/forum/math.ts).
#
# Math in code, and in raw HTML blocks, stays as it is written, as markdown
# would leave it, and so does \[math]. An expression can't contain a blank
# line, because that ends a paragraph.
#
# KaTeX draws at most MAX_EXPRESSIONS expressions in a post or message, each
# up to MAX_LENGTH characters, and none that defines a macro. A macro can copy
# its argument many times over, so a few hundred characters could make
# megabytes of HTML and freeze the reader's tab. Markdown::InsertMath shows any
# other expression as its TeX in inline code.
#
# Each token is a number between two private-use characters. An author who
# types one only repeats an expression from the same post.
#
# Returns the markdown with the tokens, and a hash of each token's Expression.
class Markdown::ExtractMath
  include Mandate

  MAX_EXPRESSIONS = 20
  MAX_LENGTH = 500

  # written is the text the author wrote, from [math] to [/math].
  Expression = Data.define(:source, :written, :drawn) do
    alias_method :drawn?, :drawn
  end

  initialize_with :markdown

  def call
    return [markdown, {}] unless markdown.match?(OPENING)

    [replace_math, expressions]
  end

  private
  # One pass through the text, in byte offsets. A regex that matched from
  # each [math] to its [/math] would scan to the end of the text for every
  # [math] that isn't closed, which made a 100KB post take seconds.
  def replace_math
    output = +""
    copied = 0
    from = 0

    while (opening = markdown.byteindex(OPENING, from))
      from = opening + OPENING_SIZE
      next if escaped?(opening)

      closing = closing_after(from)
      break if closing.nil?
      next if blank_line_after(from) < closing

      ending = closing + CLOSING_SIZE
      token = extract(opening, from, closing, ending)
      from = ending
      next unless token

      output << markdown.byteslice(copied, opening - copied) << token
      copied = ending
    end

    output << markdown.byteslice(copied, markdown.bytesize - copied)
  end

  def extract(opening, start, closing, ending)
    source = markdown.byteslice(start, closing - start).strip
    return if source.empty? || protected?(opening)

    drawn = drawable?(source)
    @drawn_count = drawn_count + 1 if drawn
    written = markdown.byteslice(opening, ending - opening)
    "\u{E000}#{expressions.size}\u{E001}".tap do |token|
      expressions[token] = Expression.new(source:, written:, drawn:)
    end
  end

  def drawable?(source)
    drawn_count < MAX_EXPRESSIONS && source.length <= MAX_LENGTH && !source.match?(MACRO_DEFINITION)
  end

  def drawn_count = @drawn_count || 0

  def escaped?(opening) = opening.positive? && markdown.getbyte(opening - 1) == BACKSLASH

  # These two searches only move forwards, so each part of the text is
  # searched once, however many [math] there are.
  def closing_after(offset)
    @closing = markdown.byteindex(CLOSING, offset) if @closing.nil? || @closing < offset
    @closing
  end

  # With no blank line left, this gives the end of the text.
  def blank_line_after(offset)
    @blank_line = markdown.byteindex(BLANK_LINE, offset) || markdown.bytesize if @blank_line.nil? || @blank_line < offset
    @blank_line
  end

  memoize
  def expressions = {}

  def protected?(offset)
    protected_ranges.bsearch { |range| range.end >= offset }&.cover?(offset)
  end

  memoize
  def protected_ranges = Markdown::RetrieveCodeRanges.(markdown)

  OPENING = /\[math\]/i
  CLOSING = %r{\[/math\]}i
  OPENING_SIZE = "[math]".bytesize
  CLOSING_SIZE = "[/math]".bytesize
  BLANK_LINE = /\n[ \t]*\n/
  BACKSLASH = "\\".ord
  # KaTeX reads a command's name as a backslash followed by letters and @, so
  # \define is another command and passes.
  MACRO_DEFINITION = /\\(?:[gex]?def|let|futurelet|global|long|(?:new|renew|provide)command)(?![a-zA-Z@])/
  private_constant :OPENING, :CLOSING, :OPENING_SIZE, :CLOSING_SIZE, :BLANK_LINE, :BACKSLASH, :MACRO_DEFINITION
end
