# Reads the title of a page on another site, from the first part of its HTML:
# its og:title, or else its <title>. FetchFromPublicWeb keeps the request off
# our own network. Only HTML has a title, so any other type raises
# LinkTitle::FetchRemote::Error, as does a page with no title.
#
# A HEAD request doesn't return the title, so this is a GET that reads at most
# MAX_BYTES and then closes the connection.
class LinkTitle::FetchRemote < FetchFromPublicWeb
  MAX_BYTES = 64.kilobytes
  CONTENT_TYPES = %w[text/html application/xhtml+xml].freeze

  private
  def accept = "text/html,application/xhtml+xml"
  def user_agent = "Exercism link previewer"
  def description = "the page"

  def read(_uri, response)
    content_type = content_type_of(response)
    raise Error, "#{content_type.presence || 'no type'} is not HTML" unless CONTENT_TYPES.include?(content_type)

    title_in(read_start(response)) || raise(Error, "the page has no title")
  end

  def read_start(response)
    body = +"".b
    response.read_body do |chunk|
      body << chunk
      break if body.bytesize >= MAX_BYTES
    end
    body.byteslice(0, MAX_BYTES).force_encoding(Encoding::UTF_8).scrub("")
  end

  def title_in(html)
    document = Nokogiri::HTML5(html)
    candidates = [document.at_css('meta[property="og:title"]')&.[]("content"), document.at_css("title")&.text]
    candidates.lazy.map { |text| text.to_s.squish }.find(&:present?)&.truncate(LinkTitle::MAX_TITLE_LENGTH)
  end
end
