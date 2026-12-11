# Finds the links in rendered HTML that show their own address, such as a URL
# written on its own, which the markdown renderer turns into a link. An
# author who wrote [some text](https://...) chose the text, so that link isn't
# one of them.
class Markdown::RetrieveBareLinks
  include Mandate

  initialize_with :fragment

  def call
    fragment.css("a[href]").select { |link| bare?(link) }
  end

  private
  # "www.example.com" links to "http://www.example.com", and
  # "https://ja.wikipedia.org/wiki/日本" to its percent-encoded address.
  def bare?(link)
    href = link["href"].to_s
    return false unless href.match?(%r{\Ahttps?://}i)

    text = link.text.strip
    [href, URI::RFC2396_PARSER.unescape(href)].any? { |address| [address, address.sub(%r{\Ahttps?://}i, "")].include?(text) }
  end
end
