# Turns [spoiler]...[/spoiler] in a post's or message's rendered HTML into a
# spoiler, which the page shows blurred until the reader clicks it. Discourse
# used the same syntax, so imported posts keep their spoilers.
#
# On one line, "the answer is [spoiler]42[/spoiler]" becomes an inline
# <span class="spoiler">. Markers in different paragraphs, with code blocks or
# more paragraphs between them, become a <div class="spoiler"> around all of
# it:
#
#   [spoiler]
#   ```ruby
#   puts 42
#   ```
#   [/spoiler]
#
# Markers in code stay as they are, and so does a marker with no partner. It
# runs after the strict scrub, which removes the class and attributes from
# anything an author writes, so only the markers make a spoiler. The saved
# HTML is the same in every language, so the page gives each spoiler its
# "Reveal spoiler" label (labelSpoilers in utils/forum/spoilers.ts).
class Markdown::RenderSpoilers
  include Mandate

  initialize_with :html

  def call
    return html unless html.to_s.match?(MARKER)

    fragment = Loofah.fragment(html)
    render!(fragment)
    fragment.to_s
  end

  private
  # Each element's children are done first, so a paragraph's own pairs are
  # inline spoilers, and only the markers left over pair across paragraphs.
  def render!(element)
    wrap_inline!(element)
    element.element_children.each { |child| render!(child) unless SKIPPED.include?(child.name) }
    wrap_blocks!(element)
  end

  def wrap_inline!(element)
    nodes = split_markers!(element)
    each_pair(nodes.map { |node| [node, marker_type(node)] }) do |open, close|
      span = build_wrapper("span", element)
      open.add_previous_sibling(span)
      nodes.slice(nodes.index(open) + 1...nodes.index(close)).each { |node| span.add_child(node) }
      open.remove
      close.remove
    end
  end

  def wrap_blocks!(element)
    markers = element.element_children.select { |child| child.name == "p" }.flat_map do |paragraph|
      paragraph.children.filter_map { |node| [node, marker_type(node)] if marker_type(node) }
    end

    each_pair(markers) do |open, close|
      div = wrap_block!(open, close)
      wrap_blocks!(div)
    end
  end

  # Moves everything from the opening marker's paragraph to the closing
  # marker's paragraph into a div. Text before the opening marker, and after
  # the closing one, stays outside it in a paragraph of its own.
  def wrap_block!(open, close)
    first = open.parent
    last = close.parent
    move_to_new_paragraph!(nodes_before(open), first, :add_previous_sibling)
    move_to_new_paragraph!(nodes_after(close), last, :add_next_sibling)
    open.remove
    close.remove
    [first, last].each { |paragraph| strip_ends!(paragraph) }

    div = build_wrapper("div", first)
    first.add_previous_sibling(div)
    node = first
    while node
      following = node.next_sibling
      div.add_child(node)
      break if node == last

      node = following
    end
    [first, last].each { |paragraph| paragraph.remove if blank?(paragraph.children) }
    div
  end

  def move_to_new_paragraph!(nodes, paragraph, position)
    return nodes.each(&:remove) if blank?(nodes)

    new_paragraph = Nokogiri::XML::Node.new("p", paragraph.document)
    nodes.each { |node| new_paragraph.add_child(node) }
    strip_ends!(new_paragraph)
    paragraph.public_send(position, new_paragraph)
  end

  # The line breaks beside a marker go with it.
  def strip_ends!(paragraph)
    first = paragraph.children.first
    first.content = first.content.lstrip if first&.text?
    last = paragraph.children.last
    last.content = last.content.rstrip if last&.text?
  end

  # Pairs each opening marker with its closing marker, and wraps only the
  # outermost pairs. The pass over the new wrapper does the pairs inside it.
  # A marker with no partner stays as text.
  def each_pair(markers)
    opened = []
    pairs = []
    markers.each_with_index do |(node, type), index|
      if type == :open
        opened << [node, index]
      elsif type == :close && opened.any?
        open, open_index = opened.pop
        pairs << [open_index, index, open, node]
      end
    end

    last_close = -1
    pairs.sort_by(&:first).each do |open_index, close_index, open, close|
      next if open_index < last_close

      last_close = close_index
      yield open, close
    end
  end

  # Gives each marker its own text node, so a marker can be found by its text.
  def split_markers!(element)
    element.children.to_a.each do |node|
      next unless node.text? && node.content.match?(MARKER) && !MARKER_ONLY.match?(node.content)

      node.content.split(SPLIT).reject(&:empty?).each do |part|
        node.add_previous_sibling(Nokogiri::XML::Text.new(part, node.document))
      end
      node.remove
    end
    element.children.to_a
  end

  def marker_type(node)
    return unless node.text?

    match = MARKER_ONLY.match(node.content)
    return unless match

    match[1].empty? ? :open : :close
  end

  def build_wrapper(name, context)
    node = Nokogiri::XML::Node.new(name, context.document)
    node["class"] = "spoiler"
    node["role"] = "button"
    node["tabindex"] = "0"
    node
  end

  def nodes_before(node) = node.parent.children.take_while { |child| child != node }
  def nodes_after(node) = node.parent.children.to_a.drop_while { |child| child != node }.drop(1)
  def blank?(nodes) = nodes.all? { |node| node.text? && node.content.strip.empty? }

  MARKER = %r{\[/?spoiler\]}i
  MARKER_ONLY = %r{\A\[(/?)spoiler\]\z}i
  SPLIT = %r{(\[/?spoiler\])}i
  SKIPPED = %w[pre code].freeze
  private_constant :MARKER, :MARKER_ONLY, :SPLIT, :SKIPPED
end
