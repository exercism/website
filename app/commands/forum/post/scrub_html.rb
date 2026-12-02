# Anyone can write a forum post, so its HTML gets a stricter scrub than the
# rest of the site's markdown. Only code keeps a class (its language-*, for
# highlighting), so a post can't borrow the site's styles, such as making a
# link look like a button. Mentions get their class after this runs (see
# Forum::Post::RenderMentions).
#
# A <time> keeps its datetime if it is an ISO 8601 date, or a date-time with
# its time zone, such as "2026-12-02" or "2026-12-02T10:00:00Z". The browser
# shows that time in each reader's own time zone.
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
    return valid_datetime?(attr.value) if attr.name == "datetime" && node.name == "time"

    attr.name == "class" && node.name == "code" && attr.value.match?(LANGUAGE_CLASS)
  end

  def valid_datetime?(value)
    return Date.valid_date?(*value.split("-").map(&:to_i)) if value.match?(DATE)
    return false unless value.match?(DATE_TIME)

    Date.valid_date?(*value.first(10).split("-").map(&:to_i)) && Time.iso8601(value).present?
  rescue ArgumentError
    false
  end

  REMOVED_ELEMENTS = %w[form input button textarea select option iframe frame object embed script style link meta].freeze
  ALLOWED_ATTRIBUTES = %w[href target rel src alt width height].freeze
  LANGUAGE_CLASS = /\Alanguage-[\w+#.-]+\z/
  DATE = /\A\d{4}-\d{2}-\d{2}\z/
  DATE_TIME = /\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,3})?(Z|[+-]\d{2}:\d{2})\z/
  private_constant :REMOVED_ELEMENTS, :ALLOWED_ATTRIBUTES, :LANGUAGE_CLASS, :DATE, :DATE_TIME
end
