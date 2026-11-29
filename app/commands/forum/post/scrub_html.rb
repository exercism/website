# Anyone can write a forum post, so its HTML gets a stricter scrub than the
# rest of the site's markdown. Only code keeps a class (its language-*, for
# highlighting), so a post can't borrow the site's styles, such as making a
# link look like a button. Mentions get their class after this runs (see
# Forum::Post::RenderMentions).
class Forum::Post::ScrubHTML
  include Mandate

  initialize_with :html

  def call
    Loofah.fragment(html).scrub!(scrubber).to_s
  end

  private
  def scrubber
    Loofah::Scrubber.new do |node|
      next unless node.element?

      if REMOVED_ELEMENTS.include?(node.name)
        node.remove
        next Loofah::Scrubber::STOP
      end

      node.attribute_nodes.each { |attr| attr.remove unless allowed_attribute?(node, attr) }
    end
  end

  def allowed_attribute?(node, attr)
    return true if ALLOWED_ATTRIBUTES.include?(attr.name)

    attr.name == "class" && node.name == "code" && attr.value.match?(LANGUAGE_CLASS)
  end

  REMOVED_ELEMENTS = %w[form input button textarea select option iframe frame object embed script style link meta].freeze
  ALLOWED_ATTRIBUTES = %w[href target rel src alt width height].freeze
  LANGUAGE_CLASS = /\Alanguage-[\w+#.-]+\z/
  private_constant :REMOVED_ELEMENTS, :ALLOWED_ATTRIBUTES, :LANGUAGE_CLASS
end
