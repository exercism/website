# Turns the emoji and track shortcodes in a post's or message's rendered HTML
# into emoji and icons (see Markdown::ReplaceShortcodes). The markdown keeps
# the shortcodes, so a post shows them however we render them later. Code is
# left alone, so ":rocket:" can still be written there.
class Markdown::RenderShortcodes
  include Mandate

  initialize_with :html

  def call
    return html unless html.to_s.match?(/:[a-z0-9_+-]+:/)

    fragment = Loofah.fragment(html)
    fragment.xpath(".//text()").each do |node|
      next unless node.content.include?(":")
      next if node.ancestors.any? { |ancestor| SKIPPED_ELEMENTS.include?(ancestor.name) }

      replaced = Markdown::ReplaceShortcodes.(node.content)
      node.replace(replaced) unless replaced == ERB::Util.html_escape(node.content).to_str
    end
    fragment.to_s
  end

  SKIPPED_ELEMENTS = %w[code pre].freeze
  private_constant :SKIPPED_ELEMENTS
end
