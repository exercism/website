# Anyone can write a forum post, so its HTML gets a stricter scrub than the
# rest of the site's markdown. Only code keeps a class (its language-*, for
# highlighting), so a post can't borrow the site's styles, such as making a
# link look like a button. Mentions get their class after this runs (see
# Forum::Post::RenderMentions).
#
# A <time> keeps its datetime if it is an ISO 8601 date, or a date-time with
# its time zone, such as "2026-12-02" or "2026-12-02T10:00:00Z". The browser
# shows that time in each reader's own time zone.
#
# Only an <img> keeps a src, so that Forum::Post::LinkRemoteImages can turn an
# image from another site into a link. Audio and video are removed, as their
# src would make the reader's browser call another site.
#
# Footnotes keep the ids the markdown renderer gives them, so their links work:
# fn-1 on the note's <li> and fnref-1 on the reference's <a>. The ids and the
# links to them get a prefix such as "user-content-3f2a9c1b-", so a post can't
# take an id that the page uses itself. The middle part comes from the post's
# HTML, so two posts on one page don't share footnote ids. A post can't have
# any other id.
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
      prefix_footnote_references(node)
      add_nofollow(node)
    end
  end

  # Markdown links get rel="nofollow" from the renderer, and links written as
  # HTML get it here.
  def add_nofollow(node)
    return unless node.name == "a" && node["href"].present?
    return if node["href"].start_with?("#")

    node["rel"] = [*node["rel"].to_s.split, "nofollow"].uniq.join(" ")
  end

  def allowed_attribute?(node, attr)
    return node.name == "img" if attr.name == "src"
    return true if ALLOWED_ATTRIBUTES.include?(attr.name)
    return valid_datetime?(attr.value) if attr.name == "datetime" && node.name == "time"
    return footnote_id?(node, attr.value) if attr.name == "id"

    attr.name == "class" && node.name == "code" && attr.value.match?(LANGUAGE_CLASS)
  end

  def footnote_id?(node, value)
    (node.name == "li" && value.match?(NOTE_ID)) || (node.name == "a" && value.match?(REFERENCE_ID))
  end

  # The ids were checked above, so each one is prefixed once, here.
  def prefix_footnote_references(node)
    node["id"] = "#{id_prefix}#{node['id']}" if node["id"].present?
    node["href"] = "##{id_prefix}#{node['href'].delete_prefix('#')}" if node.name == "a" && node["href"].to_s.match?(FOOTNOTE_LINK)
  end

  memoize
  def id_prefix = "user-content-#{Digest::SHA256.hexdigest(html.to_s).first(8)}-"

  def valid_datetime?(value)
    return Date.valid_date?(*value.split("-").map(&:to_i)) if value.match?(DATE)
    return false unless value.match?(DATE_TIME)

    Date.valid_date?(*value.first(10).split("-").map(&:to_i)) && Time.iso8601(value).present?
  rescue ArgumentError
    false
  end

  REMOVED_ELEMENTS = %w[
    form input button textarea select option iframe frame object embed script style link meta audio video source track
  ].freeze
  ALLOWED_ATTRIBUTES = %w[href target rel src alt width height].freeze
  LANGUAGE_CLASS = /\Alanguage-[\w+#.-]+\z/
  DATE = /\A\d{4}-\d{2}-\d{2}\z/
  DATE_TIME = /\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,3})?(Z|[+-]\d{2}:\d{2})\z/
  NOTE_ID = /\Afn-[\w.-]+\z/
  REFERENCE_ID = /\Afnref-[\w.-]+\z/
  FOOTNOTE_LINK = /\A#(fn|fnref)-[\w.-]+\z/
  private_constant :REMOVED_ELEMENTS, :ALLOWED_ATTRIBUTES, :LANGUAGE_CLASS, :DATE, :DATE_TIME, :NOTE_ID, :REFERENCE_ID,
    :FOOTNOTE_LINK
end
