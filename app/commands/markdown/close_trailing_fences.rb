# Ends a code block that is never closed at the first line of code that ends
# in its fence. Many posts imported from Discourse write the closing fence at
# the end of their last line of code:
#
#   ```
#   puts 42```
#   [/spoiler]
#
# Markdown would run that code block to the end of the post. This splits the
# line, so "puts 42" stays as the last line of code and the fence closes the
# block. A code block closed by a fence on a line of its own is left alone.
class Markdown::CloseTrailingFences
  include Mandate

  initialize_with :markdown

  def call
    return markdown unless markdown.match?(TRAILING_FENCE)

    # Closing one block changes what is code after it, so the markdown is read
    # again each time. Each read costs a parse, so a post can close only a few.
    text = markdown
    MAX_BLOCKS.times do
      closed = close_open_block(text)
      break unless closed

      text = closed
    end
    text
  end

  private
  def close_open_block(text)
    lines = text.lines
    Markdown::ParseDoc.(text).walk do |node|
      next unless node.type == :code_block && node.fenced?

      first_line, first_column, last_line = node.source_position.values_at(:start_line, :start_column, :end_line)
      fence = lines[first_line - 1].byteslice((first_column - 1)..)[/\A`{3,}/]
      code = lines[first_line...last_line]
      next if fence.nil? || code.empty? || code.last.match?(/\A[ \t>]*#{fence}`*[ \t]*\r?\n?\z/)

      index = code.index { |line| TRAILING_FENCE.match(line)&.[](:fence).to_s.length >= fence.length }
      next unless index

      match = TRAILING_FENCE.match(code[index])
      # The closing fence keeps the opening fence's quote markers, and its
      # list markers become spaces, so it stays in the same quote or list item.
      prefix = lines[first_line - 1].byteslice(0, first_column - 1).gsub(/[^>\t]/, " ")
      lines[first_line + index] = "#{match[:code]}\n#{prefix}#{match[:fence]}#{match[:newline]}"
      return lines.join
    end
    nil
  end

  MAX_BLOCKS = 10
  # A line of code that ends in three or more backticks.
  TRAILING_FENCE = /^(?<code>[ \t>]*[^\s>`].*?)[ \t]*(?<fence>```+)[ \t]*(?<newline>\r?\n?)$/
  private_constant :MAX_BLOCKS, :TRAILING_FENCE
end
