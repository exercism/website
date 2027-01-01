class Forum::DiscourseImport::ConvertMarkdown
  include Mandate

  initialize_with :raw, :uploads, polls: [], users: nil

  def call
    text, code = protect_code(raw.to_s.gsub("\r\n", "\n"))
    text = convert_polls(text)
    text = convert_quotes(text)
    text = convert_details(text)
    text = convert_images(text)
    text = convert_links(text)
    text = convert_bare_uploads(text)
    text = convert_track_emoji(text)
    text = convert_mentions(text)
    text = convert_math(text)
    # Collapse runs of blank lines, because the converted blocks add blank lines around themselves.
    restore_code(text.gsub(/\n{3,}/, "\n\n").strip, code)
  end

  private
  def protect_code(text)
    code = []
    text = text.gsub(FENCED_CODE) { placeholder(code, ::Regexp.last_match(0)) }
    text = protect_indented_code(text, code)
    text = text.gsub(INLINE_CODE) { placeholder(code, ::Regexp.last_match(0)) }
    [text, code]
  end

  # Protect only indented code, because indented lines after a paragraph or a list item carry it on.
  def protect_indented_code(text, code)
    output = []
    block = nil
    blanks = []
    after_blank = true
    in_list = false
    text.split("\n", -1).each do |line|
      if line.strip.empty?
        (block ? blanks : output) << line
        after_blank = true
      elsif INDENTED_LINE.match?(line) && (block || (after_blank && !in_list))
        block = (block || []) + blanks + [line]
        blanks = []
        after_blank = false
      else
        output << placeholder(code, block.join("\n")) if block
        output.concat(blanks)
        block = nil
        blanks = []
        in_list = LIST_ITEM.match?(line) || (in_list && INDENTED_LINE.match?(line))
        output << line
        after_blank = false
      end
    end
    output << placeholder(code, block.join("\n")) if block
    output.concat(blanks).join("\n")
  end

  def placeholder(code, snippet)
    code << snippet
    "\u{E000}#{code.size - 1}\u{E001}"
  end

  def restore_code(text, code) = text.gsub(/\u{E000}(\d+)\u{E001}/) { code[::Regexp.last_match(1).to_i] }

  # Convert the innermost quote first, so nested quotes become nested blockquotes.
  def convert_quotes(text)
    loop do
      converted = text.sub(QUOTE) { |_| quote(*::Regexp.last_match.captures) }
      return converted if converted == text

      text = converted
    end
  end

  def quote(attributes, body)
    handle = quote_author(attributes)
    quoted = body.strip.gsub(/\n{3,}/, "\n\n").lines.map { |line| line.strip.empty? ? ">" : "> #{line.chomp}" }.join("\n")
    attribution = handle.present? ? "@#{handle} wrote:\n" : ""
    "\n\n#{attribution}#{quoted}\n\n"
  end

  def quote_author(attributes)
    parts = attributes.to_s.split(",").map(&:strip)
    username = parts.find { |part| part.start_with?("username:") }&.delete_prefix("username:")
    (username || parts.first).to_s.strip
  end

  def convert_polls(text)
    text.gsub(POLL) do
      attributes, body = ::Regexp.last_match.captures
      name = attributes.to_s[/\bname=["']?([^"'\s\]]+)/, 1] || "poll"
      poll = Array(polls).find { |candidate| candidate[:name] == name }
      "\n\n#{Forum::DiscourseImport::ConvertPoll.(body, poll)}\n\n"
    end
  end

  def convert_details(text)
    loop do
      converted = text.sub(DETAILS) do
        summary, body = ::Regexp.last_match.captures
        "\n\n<details>\n<summary>#{summary.presence || 'Details'}</summary>\n\n#{body.strip}\n\n</details>\n\n"
      end
      return converted if converted == text

      text = converted
    end
  end

  def convert_images(text)
    text.gsub(IMAGE) do
      alt, target, title = ::Regexp.last_match.captures
      alt = alt.sub(DISCOURSE_ALT_SUFFIX, "")
      next "![#{alt}](#{target}#{title})" unless upload_reference?(target)

      url = upload_url(target)
      url ? "![#{alt}](#{url}#{title})" : alt.presence || "(image)"
    end
  end

  def convert_links(text)
    text.gsub(LINK) do |link|
      label, target = ::Regexp.last_match.captures
      next link unless upload_reference?(target)

      label = label.sub(DISCOURSE_ALT_SUFFIX, "")
      url = upload_url(target)
      url ? "[#{label}](#{url})" : label
    end
  end

  def convert_bare_uploads(text)
    text.gsub(UPLOAD_REFERENCE) { |reference| upload_url(reference) || reference }
  end

  def convert_track_emoji(text)
    text.gsub(TRACK_EMOJI) { ":lang-#{::Regexp.last_match(1).tr('_', '-')}:" }
  end

  def convert_mentions(text)
    return text if users.nil?

    usernames = text.scan(MENTION).flatten.uniq
    return text if usernames.empty?

    handles = users.handles(usernames)
    text.gsub(MENTION) { |mention| handles[::Regexp.last_match(1).downcase]&.then { |handle| "@#{handle}" } || mention }
  end

  def convert_math(text)
    text = text.gsub(DISPLAY_MATH) { "[math]\n#{::Regexp.last_match(1)}\n[/math]" }
    text.gsub(INLINE_DISPLAY_MATH) { "[math]#{::Regexp.last_match(1)}[/math]" }
  end

  def upload_reference?(target) = WHOLE_UPLOAD_REFERENCE.match?(target)

  def upload_url(reference)
    digest = digest_for(reference)
    digest && uploads.url_for(digest)
  end

  def digest_for(reference)
    match = UPLOAD_REFERENCE.match(reference)
    return match[:digest] if match[:digest]

    digest_from_base_62(match[:short] || match[:short_path])
  end

  # Decode the digest as Upload.sha1_from_base62_encoded does in Discourse.
  def digest_from_base_62(encoded)
    number = encoded.each_char.reduce(0) { |sum, char| (sum * 62) + BASE_62_DIGITS.index(char) }
    hex = number.to_s(16)
    hex.rjust(40, "0") if hex.length <= 40
  end

  BASE_62_DIGITS = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ".freeze

  FENCED_CODE = /^ {0,3}(`{3,}|~{3,})[^\n]*\n.*?^ {0,3}\1[`~]*[ \t]*$/m
  INLINE_CODE = /`[^`\n]+`/
  INDENTED_LINE = /\A(?: {4}|\t)/
  LIST_ITEM = /\A {0,3}(?:[-*+]|\d+[.)])(?:[ \t]|\z)/

  QUOTE = %r{\[quote(?:=["']?([^\]"']*)["']?)?\]\n?((?:(?!\[quote[=\]]).)*?)\n?\[/quote\]}mi
  POLL = %r{\[poll([^\]]*)\]\n?(.*?)\[/poll\]}mi
  DETAILS = %r{\[details(?:=["']?([^\]"']*)["']?)?\]\n?((?:(?!\[details[=\]]).)*?)\n?\[/details\]}mi

  DISPLAY_MATH = /^[ \t]*\$\$[ \t]*\n(.+?)\n[ \t]*\$\$[ \t]*$/m
  INLINE_DISPLAY_MATH = /\$\$(?=\S)([^\n]*?\S)\$\$(?!\d)/

  MENTION = %r{(?<![\w@./-])@(\w(?:[\w.-]*\w)?)}

  IMAGE = /!\[([^\]]*)\]\(([^)\s]+)((?:\s+"[^"]*")?)\)/
  LINK = /(?<!!)\[([^\]]*)\]\(([^)\s]+)\)/

  DISCOURSE_ALT_SUFFIX = /\|(?:\d+x\d+(?:,\s*\d+%)?|attachment|video|audio)\z/

  UPLOAD_REFERENCE = %r{
    upload://(?<short>[a-zA-Z0-9]+)(?:\.[a-zA-Z0-9]+)?
    | (?:https?://forum\.exercism\.org)?/uploads/short-url/(?<short_path>[a-zA-Z0-9]+)(?:\.[a-zA-Z0-9]+)?
    | (?:https?://forum\.exercism\.org)?/uploads/default/(?:original|optimized)/\d+X/(?:[0-9a-f]/)*
      (?<digest>[0-9a-f]{40})[_0-9a-zA-Z]*(?:\.[a-zA-Z0-9]+)?
  }x

  WHOLE_UPLOAD_REFERENCE = /\A(?:#{UPLOAD_REFERENCE})\z/

  TRACK_EMOJI = /(?<![\w:]):track_([a-z0-9_]+):/

  private_constant :BASE_62_DIGITS, :FENCED_CODE, :INLINE_CODE, :QUOTE, :POLL, :DETAILS, :IMAGE, :LINK,
    :DISCOURSE_ALT_SUFFIX, :UPLOAD_REFERENCE, :WHOLE_UPLOAD_REFERENCE, :TRACK_EMOJI,
    :DISPLAY_MATH, :INLINE_DISPLAY_MATH, :MENTION, :INDENTED_LINE, :LIST_ITEM
end
