# Turns [spoiler]...[/spoiler] in a post's or message's rendered HTML into a
# spoiler, which the page shows blurred until the reader clicks it. Discourse
# used the same syntax, so imported posts keep their spoilers.
#
# Within a paragraph, "the answer is [spoiler]42[/spoiler]" becomes an inline
# <span class="spoiler">. Markers on lines of their own, with code blocks or
# paragraphs between them, become a <div class="spoiler"> around all of it:
#
#   [spoiler]
#   ```ruby
#   puts 42
#   ```
#   [/spoiler]
#
# Markdown::SeparateSpoilerMarkers has already put each of those markers in a
# heading of its own, so each one is a whole element between the blocks, and
# this swaps it for the div's opening or closing tag.
#
# Each closing marker pairs with the nearest opening marker of the same kind
# in the same element, so every tag opened here is closed in the same element.
# Markers in code stay as they are, and so do escaped markers and a marker with
# no partner. This runs after the strict scrub, which removes the class and
# attributes from anything an author writes, so only the markers make a
# spoiler. The saved HTML is the same in every language, so the page gives
# each spoiler its "Reveal spoiler" label (labelSpoilers in
# utils/forum/spoilers.ts).
class Markdown::RenderSpoilers
  include Mandate

  initialize_with :html

  def call
    return html unless html.to_s.match?(MARKER)

    parts = html.split(TOKEN)
    pair!(parts)
    # A heading with no partner shows its marker as a paragraph.
    parts.map { |part| part.sub(BLOCK_MARKER, '<p>\k<marker></p>') }.join.delete(ESCAPED)
  end

  private
  def pair!(parts)
    elements = [] # Each open element, as its name and the index of its tag.
    openings = Hash.new { |hash, key| hash[key] = [] }

    parts.each_with_index do |part, index|
      if (tag = TAG.match(part))
        enter_or_leave!(elements, tag, index)
        next
      end

      marker = BLOCK_MARKER.match(part) || INLINE_MARKER.match(part)
      next if marker.nil? || elements.any? { |name, _| CODE.include?(name) }

      kind = marker.names.include?("block") ? :block : :inline
      if marker[:closing].empty?
        openings[[elements.last, kind]] << index
      elsif (opening = openings[[elements.last, kind]].pop)
        parts[opening], parts[index] = TAGS.fetch(kind)
      end
    end
  end

  def enter_or_leave!(elements, tag, index)
    name = tag[:name].downcase
    return if VOID.include?(name)

    tag[:closing].empty? ? elements.push([name, index]) : elements.pop
  end

  ATTRIBUTES = %(class="spoiler" role="button" tabindex="0").freeze
  TAGS = {
    block: [%(<div #{ATTRIBUTES}>), "</div>"],
    inline: [%(<span #{ATTRIBUTES}>), "</span>"]
  }.freeze
  BLOCK = Markdown::SeparateSpoilerMarkers::BLOCK
  ESCAPED = Markdown::SeparateSpoilerMarkers::ESCAPED
  MARKER = %r{\[#{ESCAPED}?/?spoiler\]}i
  BLOCK_MARKER = %r{\A<h\d>(?<block>#{BLOCK})(?<marker>\[(?<closing>/?)spoiler\])</h\d>\z}i
  INLINE_MARKER = %r{\A\[(?<closing>/?)spoiler\]\z}i
  # The scrub escapes every < and > in text and attributes, so each < starts a
  # tag and the next > ends it.
  TAG = %r{\A<(?<closing>/?)(?<name>[a-z][a-z0-9]*)[^>]*>\z}i
  TOKEN = %r{(<h\d>#{BLOCK}\[/?spoiler\]</h\d>|<[^>]*>|\[/?spoiler\])}i
  VOID = %w[area br col embed hr img input source track wbr].freeze
  CODE = %w[code pre].freeze
  private_constant :ATTRIBUTES, :TAGS, :BLOCK, :ESCAPED, :MARKER, :BLOCK_MARKER, :INLINE_MARKER, :TAG, :TOKEN, :VOID, :CODE
end
