# Commonmarker has no renderer to subclass, so this edits the parsed document
# (using attributes for what Commonmarker can express, and raw HTML nodes for
# the rest) and then lets Commonmarker render it.
class Markdown::RenderHTML
  include Mandate

  initialize_with :doc, nofollow_links: false, heading_ids: true

  def call
    Transformer.new(nofollow_links:, heading_ids:).transform(doc)
    doc.to_html(options: Markdown::ParseDoc::OPTIONS)
  end

  class Transformer
    def initialize(nofollow_links:, heading_ids:)
      @nofollow_links = nofollow_links
      @heading_ids = heading_ids
      @heading_id_counts = Hash.new(0)
    end

    def transform(doc)
      doc.walk do |node|
        case node.type
        when :heading then heading(node)
        when :link then link(node)
        when :image then image(node)
        when :table then table(node)
        when :code_block then code_block(node)
        end
      end
    end

    private
    attr_reader :nofollow_links, :heading_ids, :heading_id_counts

    def heading(node)
      return unless heading_ids

      node.attributes = { id: heading_id(node) }
    end

    def heading_id(node)
      title = "h-#{heading_string_content(node).join('-').parameterize}"
      unique_title = heading_id_counts[title].zero? ? title : "#{title}-#{heading_id_counts[title]}"
      heading_id_counts[title] = heading_id_counts[title] + 1
      unique_title
    end

    def heading_string_content(node)
      return node.string_content if %i[text code].include?(node.type)

      node.each.map { |n| heading_string_content(n) }
    end

    def image(node)
      m = IMAGE_URL_REGEX.match(node.url)
      return if m.nil?

      if m[:path].end_with?('-invertible')
        add_class(node, IMAGE_CLASS_INVERTIBLE)
      elsif m[:path].end_with?('-light')
        add_class(node, IMAGE_CLASS_LIGHT_THEME)
        node.insert_after(image_variant(node, "#{m[:path][0..-7]}-dark.#{m[:extension]}#{m[:query_string]}",
          IMAGE_CLASS_DARK_THEME))
      elsif m[:path].end_with?('-dark')
        node.insert_before(image_variant(node, "#{m[:path][0..-6]}-light.#{m[:extension]}#{m[:query_string]}",
          IMAGE_CLASS_LIGHT_THEME))
        add_class(node, IMAGE_CLASS_DARK_THEME)
      end
    end

    def add_class(node, class_name)
      node.attributes = { classes: [class_name] }
    end

    def image_variant(node, url, class_name)
      Commonmarker::Node.new(:image, url:, title: node.title).tap do |variant|
        alt = Commonmarker::Node.new(:text)
        alt.string_content = image_alt(node)
        variant.append_child(alt)
        add_class(variant, class_name)
      end
    end

    def image_alt(node)
      node.walk.filter_map do |n|
        case n.type
        when :text, :code then n.string_content
        when :softbreak, :linebreak then " "
        end
      end.join
    end

    def link(node)
      # TODO: re-enable once we figure out how to do custom scrubbing
      # return vimeo_link(node) if vimeo_link?(node)

      original_url = node.url
      uri = begin
        Addressable::URI.parse(original_url)
      rescue Addressable::URI::InvalidURIError
        nil
      end

      node.url = link_href(uri)

      attributes = {}
      if external_url?(uri)
        attributes['target'] = '_blank'
        attributes['rel'] = "noreferrer#{' nofollow' if nofollow_links}"
      else
        attributes['rel'] = 'nofollow' if nofollow_links
        attributes['data-turbo'] = 'false' if uri&.fragment.present?
      end
      attributes.merge!(link_tooltip_attributes(original_url))
      node.attributes = { pairs: attributes } if attributes.present?
    end

    def link_href(uri)
      return '' if uri.nil?
      return uri.to_s if uri.fragment.blank? || uri.fragment.start_with?('h-')
      return uri.to_s if external_url?(uri)
      return uri.to_s if uri.path.present? && !HEADING_ID_PATHS_REGEX.match(uri.path)

      uri.fragment = "h-#{uri.fragment}"
      uri.to_s
    end

    def external_url?(uri)
      return false if uri.nil?
      return false if uri.scheme.nil?
      return true unless %w[https http].include?(uri.scheme)
      return false if %w[exercism.io exercism.lol local.exercism.io exercism.org local.exercism.io].include?(uri.host)

      true
    rescue StandardError
      true
    end

    def link_tooltip_attributes(url)
      link_match = %r{^(?<url>https?://(?<local>local\.)?exercism\.(?<domain>io|lol|org))?/tracks/(?<track>[^/]+)/(?<type>concept|exercise)s/(?<slug>[^/#?]+)(?:/|[#?]\w*)?$}.match(url) # rubocop:disable Layout/LineLength
      return {} unless link_match

      endpoint = Exercism::Routes.send("tooltip_track_#{link_match[:type]}_path", link_match[:track], link_match[:slug])
      { 'data-tooltip-type' => link_match[:type], 'data-endpoint' => endpoint }
    end

    def table(node)
      node.insert_before(html_block("<div class='c-responsive-table-wrapper'>\n"))
      node.insert_after(html_block("</div>\n"))
    end

    def code_block(node)
      return note_block(node) if NOTE_BLOCK_FENCES.include?(node.fence_info)

      node.fence_info = 'plain' if node.fence_info.blank?
    end

    def note_block(node)
      type = node.fence_info.split('/')[1]
      content = Markdown::Render.(node.string_content, :doc)
      transform(content)

      node.replace(html_block(<<~HTML))
        <div class="c-textblock-#{type}"><div class="c-textblock-header">#{type.titleize}</div><div class="c-textblock-content">#{content.to_html(options: Markdown::ParseDoc::OPTIONS)}</div></div>
      HTML
    end

    def html_block(html)
      Commonmarker::Node.new(:html_block).tap { |n| n.literal = html }
    end

    NOTE_BLOCK_FENCES = %w[exercism/note exercism/caution exercism/advanced].freeze
    IMAGE_URL_REGEX = /^(?<path>.+)\.(?<extension>jpe?g|png|gif|svg)(?<query_string>\?.+)?$/i
    IMAGE_CLASS_INVERTIBLE = 'c-img-invertible'.freeze
    IMAGE_CLASS_LIGHT_THEME = 'c-img-light-theme'.freeze
    IMAGE_CLASS_DARK_THEME = 'c-img-dark-theme'.freeze
    HEADING_ID_PATHS_REGEX = %r{^(/docs/|/tracks/[^/]+/(concepts|exercises)/)}
    private_constant :NOTE_BLOCK_FENCES, :IMAGE_URL_REGEX, :IMAGE_CLASS_INVERTIBLE,
      :IMAGE_CLASS_LIGHT_THEME, :IMAGE_CLASS_DARK_THEME, :HEADING_ID_PATHS_REGEX
  end
end
