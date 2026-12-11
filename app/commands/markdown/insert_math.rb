# Puts the expressions taken out by Markdown::ExtractMath back into the
# rendered HTML, as text marked as math. An expression that is a paragraph on
# its own becomes display math, <pre data-math="display">, and any other
# becomes inline math, <code data-math="inline">. The browser draws them with
# KaTeX (utils/forum/math.ts). Readers without JavaScript, search excerpts and
# anything else that reads the HTML get the TeX, treated as code. An
# expression that KaTeX won't draw (see Markdown::ExtractMath) becomes plain
# inline code, which the browser leaves as it is, so it reads as TeX, as an
# expression that KaTeX fails to draw does.
#
# This runs after the strict scrub, which removes any data-math the markdown
# writes itself.
class Markdown::InsertMath
  include Mandate

  initialize_with :html, :expressions

  def call
    return html if expressions.empty?

    fragment = Loofah.fragment(html)
    fragment.css("p").each { |paragraph| insert_display(paragraph) }
    fragment.xpath(".//text()").each { |node| insert_inline(node) }
    fragment.xpath(".//@*").each { |attribute| restore_written(attribute) }
    # Without the default formatting, which adds a line break after a code
    # element at the end of a heading.
    fragment.to_html(save_with: Nokogiri::XML::Node::SaveOptions::AS_HTML)
  end

  private
  def insert_display(paragraph)
    expression = expressions[paragraph.text.strip]
    return unless expression&.drawn? && paragraph.element_children.empty?

    paragraph.replace(math_node("pre", "display", expression.source, paragraph.document))
  end

  def insert_inline(node)
    return unless node.content.match?(tokens)

    parts = node.content.split(/(#{tokens})/).reject(&:empty?)
    node.replace(Nokogiri::XML::NodeSet.new(node.document, parts.map { |part| inline_node(part, node.document) }))
  end

  def inline_node(part, document)
    expression = expressions[part]
    return Nokogiri::XML::Text.new(part, document) if expression.nil?
    return code_node(expression.source, document) unless expression.drawn?

    math_node("code", "inline", expression.source, document)
  end

  # A token in an attribute, such as a link's address, goes back to the text
  # the author wrote. Markdown escapes a token in an address, so the escaped
  # form is replaced too. The text starts with "[", so it can't make an
  # address that the scrub would have removed.
  def restore_written(attribute)
    attribute.value = attribute.value.gsub(attribute_tokens) { |token| attribute_sources[token] }
  end

  memoize
  def attribute_sources
    expressions.each_with_object({}) do |(token, expression), sources|
      sources[token] = expression.written
      sources[ERB::Util.url_encode(token)] = expression.written
    end
  end

  memoize
  def attribute_tokens = Regexp.union(attribute_sources.keys)

  def math_node(name, style, source, document)
    Nokogiri::XML::Node.new(name, document).tap do |node|
      node["data-math"] = style
      node.content = source
    end
  end

  def code_node(source, document)
    Nokogiri::XML::Node.new("code", document).tap { |node| node.content = source }
  end

  memoize
  def tokens = Regexp.union(expressions.keys)
end
