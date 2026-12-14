# Swaps each spoiler in a post's or message's rendered HTML for a placeholder,
# such as "(spoiler hidden, view it on Exercism)". Emails use this, because an
# email can't blur a spoiler or collapse a <details> block, so the reader opens
# Exercism to see what it hides.
#
# Both kinds of spoiler go: a [spoiler] (see Markdown::RenderSpoilers) and a
# <details> block. A spoiler within a paragraph becomes an inline placeholder,
# and a block becomes a paragraph of its own. The strict scrub removes any
# class an author writes, so an author can't hide other text this way.
class Markdown::HideSpoilers
  include Mandate

  initialize_with :html, :placeholder

  def call
    fragment = Loofah.fragment(html.to_s)
    outermost_spoilers(fragment).each { |node| node.replace(placeholder_for(node)) }
    fragment.to_s
  end

  private
  def outermost_spoilers(fragment)
    fragment.css(SELECTOR).reject { |node| node.ancestors.any? { |ancestor| spoiler?(ancestor) } }
  end

  def spoiler?(node)
    node.element? && (node.name == "details" || node.classes.include?("spoiler"))
  end

  def placeholder_for(node)
    em = Nokogiri::XML::Node.new("em", node.document)
    em.content = placeholder
    return em if node.name == "span" || node.parent&.name == "p"

    paragraph = Nokogiri::XML::Node.new("p", node.document)
    paragraph.add_child(em)
    paragraph
  end

  SELECTOR = "details, .spoiler".freeze
  private_constant :SELECTOR
end
