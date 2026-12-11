class Markdown::Parse
  include Mandate

  # TODO: (Optional) This needs fixing in mandate but I don't know
  # how to do it without breaking hashes passed as the
  # last argument
  def self.call(*args, **kwargs)
    new(*args, **kwargs).()
  end

  # strict is for markdown that anyone can write, such as forum posts and
  # private messages (see StrictScrubber). A strict parse never embeds videos,
  # because the players' iframes and styles are what it removes.
  initialize_with :text, nofollow_links: false, strip_h1: true, lower_heading_levels_by: 1, heading_ids: true, embeds: true,
    strict: false, autolink: false

  def call
    return "" if text.blank?
    return sanitized_html if strict

    embeds ? embed_videos(sanitized_html) : sanitized_html
  end

  private
  memoize
  def sanitized_html
    fragment = Loofah.fragment(raw_html).
      scrub!(REMOVE_COMMENTS).
      scrub!(REMOVE_DATA_ATTRIBUTES).
      scrub!(:escape)
    fragment.scrub!(StrictScrubber.new(raw_html)) if strict
    fragment.to_s
  end

  # Turns links to Vimeo, Loom and YouTube videos into embedded players.
  def embed_videos(html)
    # rubocop:disable Style/MultilineBlockChain
    html.
      gsub(%r{<p><a href="https://player\.vimeo\.com/video/(\d+\?h=[0-9a-z]+)"[^>]*?>[^<]+</a></p>}) do
        %(<div style="padding:56.25% 0 0 0;position:relative;"><iframe src="https://player.vimeo.com/video/#{Regexp.last_match(1)}&badge=0&amp;autopause=0&amp;player_id=0&amp;app_id=58479" frameborder="0" allow="autoplay; fullscreen; picture-in-picture" allowfullscreen style="position:absolute;top:0;left:0;width:100%;height:100%;" title="X Exercism_ Tutorial Your first mentoring session 1.m4v"></iframe></div><script src="https://player.vimeo.com/api/player.js"></script>) # rubocop:disable Layout/LineLength
      end.
      gsub(%r{<p><a href="https://player\.vimeo\.com/video/(\d+)"[^>]*?>[^<]+</a></p>}) do
        %(<div style="padding:56.25% 0 0 0;position:relative;"><iframe src="https://player.vimeo.com/video/#{Regexp.last_match(1)}?badge=0&amp;autopause=0&amp;player_id=0&amp;app_id=58479" frameborder="0" allow="autoplay; fullscreen; picture-in-picture" allowfullscreen style="position:absolute;top:0;left:0;width:100%;height:100%;" title="X Exercism_ Tutorial Your first mentoring session 1.m4v"></iframe></div><script src="https://player.vimeo.com/api/player.js"></script>) # rubocop:disable Layout/LineLength
      end.
      gsub(%r{<p><a href="https://www\.loom\.com/share/([^"]+)"></a></p>}) do
        %(<div style="position: relative; padding-bottom: 64.90384615384616%; height: 0;"><iframe src="https://www.loom.com/embed/#{Regexp.last_match(1)}" frameborder="0" webkitallowfullscreen mozallowfullscreen allowfullscreen style="position: absolute; top: 0; left: 0; width: 100%; height: 100%;"></iframe></div>) # rubocop:disable Layout/LineLength
      end.
      gsub(%r{<p><a href="https://www.youtube.com/embed/([\w-]+)"[^>]*?>[^<]+</a></p>}) do
        %(<div style="padding:56.25% 0 0 0;position:relative;margin-top:16px;margin-bottom:16px;"><iframe src="https://www.youtube.com/embed/#{Regexp.last_match(1)}" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowFull  style="position:absolute;top:0;left:0;width:100%;height:100%;"></iframe></div>) # rubocop:disable Layout/LineLength
      end.
      gsub(%r{<p><a href="https://www\.youtube\.com/watch\?v=([\w-]+)"[^>]*?>([^<]+)</a></p>}) do
        original, video_id, link_text = Regexp.last_match.to_a
        thumbnail_url = CGI.unescapeHTML(link_text)
        next original unless thumbnail_url.start_with?("https://")

        %(<a href="https://www.youtube.com/watch?v=#{video_id}" style="display:block; box-shadow: 0px 2px 4px #0F0923">\n<img src="#{CGI.escapeHTML(thumbnail_url)}" style="width:100%; display:block"/>\n</a>) # rubocop:disable Layout/LineLength
      end
    # rubocop:enable Style/MultilineBlockChain
  end

  memoize
  def raw_html
    doc = Markdown::Render.(text, :doc, strip_h1:, lower_heading_levels_by:, autolink:)
    Markdown::RenderHTML.(doc, nofollow_links:, heading_ids:)
  end

  ALLOWED_ATTRIBUTE_NAMES = %w[id href target rel class style width height alt src].freeze
  ALLOWED_TOOLTIP_TYPES = %w[concept exercise].freeze

  REMOVE_COMMENTS = Loofah::Scrubber.new do |node|
    node.remove if node.name == "comment"
  end

  REMOVE_DATA_ATTRIBUTES = Loofah::Scrubber.new do |node|
    node.attribute_nodes.each do |attr_node|
      next if ALLOWED_ATTRIBUTE_NAMES.include?(attr_node.node_name)
      next if attr_node.node_name == 'data-tooltip-type' && ALLOWED_TOOLTIP_TYPES.include?(attr_node.value)
      next if attr_node.node_name == 'data-endpoint' && attr_node.value.match?(%r{\A/[^/\\]})
      next if attr_node.node_name == 'data-turbo'
      next if attr_node.node_name == 'datetime' && node.name == 'time'

      attr_node.remove
    end
  end
  private_constant :ALLOWED_ATTRIBUTE_NAMES, :ALLOWED_TOOLTIP_TYPES, :REMOVE_COMMENTS, :REMOVE_DATA_ATTRIBUTES

  # Anyone can write a forum post or a private message, so their HTML gets a
  # stricter scrub than the rest of the site's markdown. Only code keeps a
  # class (its language-*, for highlighting), so a post can't borrow the
  # site's styles, such as making a link look like a button. Mentions get
  # their class after this runs (see Forum::Post::RenderMentions).
  #
  # A <time> keeps its datetime if it is an ISO 8601 date, or a date-time with
  # its time zone, such as "2026-12-02" or "2026-12-02T10:00:00Z". The browser
  # shows that time in each reader's own time zone.
  #
  # Only an <img> keeps a src, so that Markdown::LinkRemoteImages can turn an
  # image from another site into a link. Audio and video are removed, as their
  # src would make the reader's browser call another site.
  #
  # Footnotes keep the ids the markdown renderer gives them, so their links
  # work: fn-1 on the note's <li> and fnref-1 on the reference's <a>. The ids
  # and the links to them get a prefix such as "user-content-3f2a9c1b-", so a
  # post can't take an id that the page uses itself. The middle part comes
  # from the HTML, so two posts on one page don't share footnote ids. A post
  # can't have any other id.
  class StrictScrubber < Loofah::Scrubber
    def initialize(html) # rubocop:disable Lint/MissingSuper
      @direction = :top_down
      @id_prefix = "user-content-#{Digest::SHA256.hexdigest(html.to_s).first(8)}-"
    end

    def scrub(node)
      return CONTINUE unless node.element?

      if REMOVED_ELEMENTS.include?(node.name)
        node.remove
        return STOP
      end

      node.attribute_nodes.each { |attr| attr.remove unless allowed_attribute?(node, attr) }
      show_back_link_as_text(node)
      prefix_footnote_references(node)
      add_nofollow(node)
      CONTINUE
    end

    private
    attr_reader :id_prefix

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

    # Some fonts have no ↩, and the browser then draws it as a large emoji. The
    # variation selector asks for the plain arrow.
    def show_back_link_as_text(node)
      return unless node.name == "a" && node["href"].to_s.match?(BACK_LINK)

      arrow = node.children.first
      arrow.content = arrow.content.sub(/\A↩(?!\uFE0E)/, "↩\uFE0E") if arrow&.text?
    end

    # The ids were checked above, so each one is prefixed once, here.
    def prefix_footnote_references(node)
      node["id"] = "#{id_prefix}#{node['id']}" if node["id"].present?
      node["href"] = "##{id_prefix}#{node['href'].delete_prefix('#')}" if node.name == "a" && node["href"].to_s.match?(FOOTNOTE_LINK)
    end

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
    BACK_LINK = /\A#fnref-[\w.-]+\z/
    private_constant :REMOVED_ELEMENTS, :ALLOWED_ATTRIBUTES, :LANGUAGE_CLASS, :DATE, :DATE_TIME, :NOTE_ID, :REFERENCE_ID,
      :FOOTNOTE_LINK, :BACK_LINK
  end
  private_constant :StrictScrubber
end
