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
# A token in a tag, such as in a link's address, goes back to the text the
# author wrote. Markdown percent-encodes a token in an address, so that form
# is replaced too. The text starts with "[", so it can't make an address that
# the scrub would have removed.
#
# This runs after the strict scrub, which removes any data-math the markdown
# writes itself. The scrub escapes every < and > in text and attributes, so
# each < starts a tag and the next > ends it.
class Markdown::InsertMath
  include Mandate

  initialize_with :html, :expressions

  def call
    return html if expressions.empty?

    html.gsub(PART) do |part|
      if (token = Regexp.last_match(:display))
        expression = expressions[token]
        expression&.drawn? ? math("pre", "display", expression.source) : "<p>#{inline(token)}</p>"
      elsif part.start_with?("<")
        restore_written(part)
      else
        inline(part)
      end
    end
  end

  private
  def inline(token)
    expression = expressions[token]
    return token if expression.nil?
    return "<code>#{escape(expression.source)}</code>" unless expression.drawn?

    math("code", "inline", expression.source)
  end

  # In an address, the written text is percent-encoded as Nokogiri would
  # encode it.
  def restore_written(tag)
    tag.
      gsub(TOKEN) { |token| written(token) || token }.
      gsub(ENCODED_TOKEN) { |encoded| written(CGI.unescape(encoded)) { |text| text.gsub(/[^!-~]/) { |char| ERB::Util.url_encode(char) } } || encoded }
  end

  def written(token)
    text = expressions[token]&.written
    return if text.nil?

    escape(block_given? ? yield(text) : text, ATTRIBUTE_ESCAPES)
  end

  def math(name, style, source) = %(<#{name} data-math="#{style}">#{escape(source)}</#{name}>)

  def escape(text, escapes = TEXT_ESCAPES) = text.gsub(Regexp.union(escapes.keys), escapes)

  TOKEN = /\u{E000}\d+\u{E001}/
  ENCODED_TOKEN = /%EE%80%80\d+%EE%80%81/
  # A paragraph that holds only a token, any other tag, or a token in text.
  PART = %r{<p>(?<display>#{TOKEN.source})</p>|<[^>]*>|#{TOKEN.source}}
  TEXT_ESCAPES = { "&" => "&amp;", "<" => "&lt;", ">" => "&gt;" }.freeze
  ATTRIBUTE_ESCAPES = TEXT_ESCAPES.merge('"' => "&quot;").freeze
  private_constant :TOKEN, :ENCODED_TOKEN, :PART, :TEXT_ESCAPES, :ATTRIBUTE_ESCAPES
end
