class Markdown::Parse
  include Mandate

  # TODO: (Optional) This needs fixing in mandate but I don't know
  # how to do it without breaking hashes passed as the
  # last argument
  def self.call(*args, **kwargs)
    new(*args, **kwargs).()
  end

  initialize_with :text, nofollow_links: false, strip_h1: true, lower_heading_levels_by: 1, heading_ids: true, embeds: true

  def call
    return "" if text.blank?

    embeds ? embed_videos(sanitized_html) : sanitized_html
  end

  private
  memoize
  def sanitized_html
    Loofah.fragment(raw_html).
      scrub!(REMOVE_COMMENTS).
      scrub!(REMOVE_DATA_ATTRIBUTES).
      scrub!(:escape).
      to_s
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
    doc = Markdown::Render.(text, :doc, strip_h1:, lower_heading_levels_by:)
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
end
