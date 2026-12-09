# Turns a Discourse private message's raw markdown into ours. Discourse adds
# its own syntax to markdown, so this rewrites the parts that our renderer
# would show as text:
#
# - [quote="alice, post:3, topic:12"]...[/quote] becomes "@alice wrote:" and a
#   blockquote.
# - [details="Summary"]...[/details] becomes a <details> block.
# - [poll]...[/poll] loses its tags, so the options stay as a list.
# - Uploads (upload://<base62 sha1>.png and /uploads/default/... URLs) point
#   to our copies in uploaded images. An upload with no copy becomes its name.
# - Image sizes in alt text ("![photo|690x388](...)") are dropped.
# - Common emoji shortcodes (:slight_smile:) become the emoji.
#
# Code blocks and inline code are left exactly as they are.
class Conversation::DiscourseImport::ConvertMarkdown
  include Mandate

  initialize_with :raw, :uploads

  def call
    text, code = protect_code(raw.to_s.gsub("\r\n", "\n"))
    text = convert_polls(text)
    text = convert_quotes(text)
    text = convert_details(text)
    text = convert_images(text)
    text = convert_links(text)
    text = convert_bare_uploads(text)
    text = convert_emoji(text)
    # The blocks above add blank lines around themselves.
    restore_code(text.gsub(/\n{3,}/, "\n\n").strip, code)
  end

  private
  # Swaps each code block and code span for a placeholder, so that nothing
  # below changes code. The placeholders use characters from Unicode's
  # private use area, which messages don't contain.
  def protect_code(text)
    code = []
    text = text.gsub(FENCED_CODE) { placeholder(code, ::Regexp.last_match(0)) }
    text = text.gsub(INLINE_CODE) { placeholder(code, ::Regexp.last_match(0)) }
    [text, code]
  end

  def placeholder(code, snippet)
    code << snippet
    "\u{E000}#{code.size - 1}\u{E001}"
  end

  def restore_code(text, code) = text.gsub(/\u{E000}(\d+)\u{E001}/) { code[::Regexp.last_match(1).to_i] }

  # Converts the innermost quote first, so nested quotes nest as blockquotes.
  def convert_quotes(text) = convert_innermost(text, QUOTE) { |attributes, body| quote(attributes, body) }

  def quote(attributes, body)
    handle = attributes.to_s.split(",").first.to_s.strip
    quoted = body.strip.gsub(/\n{3,}/, "\n\n").lines.map { |line| line.strip.empty? ? ">" : "> #{line.chomp}" }.join("\n")
    attribution = handle.present? ? "@#{handle} wrote:\n" : ""
    "\n\n#{attribution}#{quoted}\n\n"
  end

  def convert_details(text)
    convert_innermost(text, DETAILS) do |summary, body|
      "\n\n<details>\n<summary>#{summary.presence || 'Details'}</summary>\n\n#{body.strip}\n\n</details>\n\n"
    end
  end

  def convert_innermost(text, pattern)
    loop do
      converted = text.sub(pattern) { |_| yield(*::Regexp.last_match.captures) }
      return converted if converted == text

      text = converted
    end
  end

  def convert_polls(text) = text.gsub(POLL) { "\n\n#{::Regexp.last_match(1).strip}\n\n" }

  def convert_images(text)
    text.gsub(IMAGE) do
      alt, target, title = ::Regexp.last_match.captures
      alt = alt.sub(DISCOURSE_ALT_SUFFIX, "")
      next "![#{alt}](#{target}#{title})" unless upload_reference?(target)

      url = upload_url(target)
      url ? "![#{alt}](#{url}#{title})" : alt.presence || "(image)"
    end
  end

  # Discourse writes attachments as "[report.pdf|attachment](upload://...)".
  def convert_links(text)
    text.gsub(LINK) do |link|
      label, target = ::Regexp.last_match.captures
      next link unless upload_reference?(target)

      label = label.sub(DISCOURSE_ALT_SUFFIX, "")
      url = upload_url(target)
      url ? "[#{label}](#{url})" : label
    end
  end

  # Uploads outside markdown images and links, such as <img src="upload://...">.
  def convert_bare_uploads(text)
    text.gsub(UPLOAD_REFERENCE) { |reference| upload_url(reference) || reference }
  end

  def convert_emoji(text)
    text.gsub(EMOJI_SHORTCODE) { |shortcode| EMOJI[::Regexp.last_match(1)] || shortcode }
  end

  def upload_reference?(target) = WHOLE_UPLOAD_REFERENCE.match?(target)

  def upload_url(reference)
    digest = digest_for(reference)
    digest && uploads.url_for(digest)
  end

  # The upload's SHA1, which Discourse finds uploads by.
  def digest_for(reference)
    match = UPLOAD_REFERENCE.match(reference)
    return match[:digest] if match[:digest]

    digest_from_base_62(match[:short] || match[:short_path])
  end

  # Discourse's short upload URLs hold the file's SHA1 written in base 62
  # (Upload.sha1_from_base62_encoded in Discourse).
  def digest_from_base_62(encoded)
    number = encoded.each_char.reduce(0) { |sum, char| (sum * 62) + BASE_62_DIGITS.index(char) }
    hex = number.to_s(16)
    hex.rjust(40, "0") if hex.length <= 40
  end

  BASE_62_DIGITS = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ".freeze

  FENCED_CODE = /^ {0,3}(`{3,}|~{3,})[^\n]*\n.*?^ {0,3}\1[`~]*[ \t]*$/m
  INLINE_CODE = /`[^`\n]+`/

  # The innermost [quote] or [details], with no other one inside it.
  QUOTE = %r{\[quote(?:=["']?([^\]"']*)["']?)?\]\n?((?:(?!\[quote[=\]]).)*?)\n?\[/quote\]}mi
  DETAILS = %r{\[details(?:=["']?([^\]"']*)["']?)?\]\n?((?:(?!\[details[=\]]).)*?)\n?\[/details\]}mi
  POLL = %r{\[poll[^\]]*\]\n?(.*?)\[/poll\]}mi

  IMAGE = /!\[([^\]]*)\]\(([^)\s]+)((?:\s+"[^"]*")?)\)/
  LINK = /(?<!!)\[([^\]]*)\]\(([^)\s]+)\)/

  # "|690x388", "|690x388, 50%", "|attachment", "|video" and "|audio".
  DISCOURSE_ALT_SUFFIX = /\|(?:\d+x\d+(?:,\s*\d+%)?|attachment|video|audio)\z/

  UPLOAD_REFERENCE = %r{
    upload://(?<short>[a-zA-Z0-9]+)(?:\.[a-zA-Z0-9]+)?
    | (?:https?://forum\.exercism\.org)?/uploads/short-url/(?<short_path>[a-zA-Z0-9]+)(?:\.[a-zA-Z0-9]+)?
    | (?:https?://forum\.exercism\.org)?/uploads/default/(?:original|optimized)/\d+X/(?:[0-9a-f]/)*
      (?<digest>[0-9a-f]{40})[_0-9a-zA-Z]*(?:\.[a-zA-Z0-9]+)?
  }x

  WHOLE_UPLOAD_REFERENCE = /\A(?:#{UPLOAD_REFERENCE})\z/

  # Discourse writes a skin tone after the name, as in ":wave:t2:".
  EMOJI_SHORTCODE = /:([a-z0-9_+-]+):(?:t\d:)?/

  # The emoji people use most on Discourse. Any other shortcode stays as text.
  EMOJI = {
    "slight_smile" => "🙂", "smile" => "😄", "smiley" => "😃", "grinning" => "😀", "grin" => "😁",
    "laughing" => "😆", "sweat_smile" => "😅", "joy" => "😂", "rofl" => "🤣", "wink" => "😉",
    "blush" => "😊", "innocent" => "😇", "upside_down_face" => "🙃", "relieved" => "😌",
    "heart_eyes" => "😍", "smiling_face_with_three_hearts" => "🥰", "thinking" => "🤔",
    "neutral_face" => "😐", "expressionless" => "😑", "roll_eyes" => "🙄", "smirk" => "😏",
    "confused" => "😕", "slightly_frowning_face" => "🙁", "frowning" => "😦", "cry" => "😢",
    "sob" => "😭", "scream" => "😱", "flushed" => "😳", "sweat" => "😓", "sunglasses" => "😎",
    "nerd_face" => "🤓", "partying_face" => "🥳", "exploding_head" => "🤯", "face_with_monocle" => "🧐",
    "stuck_out_tongue" => "😛", "stuck_out_tongue_winking_eye" => "😜", "zany_face" => "🤪",
    "facepalm" => "🤦", "man_facepalming" => "🤦‍♂️", "woman_facepalming" => "🤦‍♀️", "shrug" => "🤷",
    "+1" => "👍", "thumbsup" => "👍", "-1" => "👎", "thumbsdown" => "👎", "clap" => "👏",
    "wave" => "👋", "pray" => "🙏", "raised_hands" => "🙌", "muscle" => "💪", "ok_hand" => "👌",
    "point_up" => "☝️", "point_right" => "👉", "eyes" => "👀", "heart" => "❤️", "purple_heart" => "💜",
    "blue_heart" => "💙", "green_heart" => "💚", "yellow_heart" => "💛", "orange_heart" => "🧡",
    "broken_heart" => "💔", "sparkles" => "✨", "star" => "⭐", "star_struck" => "🤩", "fire" => "🔥",
    "tada" => "🎉", "rocket" => "🚀", "bulb" => "💡", "warning" => "⚠️", "white_check_mark" => "✅",
    "heavy_check_mark" => "✔️", "x" => "❌", "question" => "❓", "exclamation" => "❗",
    "100" => "💯", "bug" => "🐛", "robot" => "🤖", "wrench" => "🔧", "hammer" => "🔨",
    "books" => "📚", "memo" => "📝", "pencil" => "✏️", "link" => "🔗", "computer" => "💻",
    "coffee" => "☕", "trophy" => "🏆", "gift" => "🎁", "beers" => "🍻", "cake" => "🍰",
    "see_no_evil" => "🙈", "hugs" => "🤗", "slightly_smiling_face" => "🙂", "disappointed" => "😞",
    "worried" => "😟", "grimacing" => "😬", "astonished" => "😲", "open_mouth" => "😮",
    "heavy_plus_sign" => "➕", "arrow_right" => "➡️", "arrow_up" => "⬆️", "arrow_down" => "⬇️"
  }.freeze

  private_constant :BASE_62_DIGITS, :FENCED_CODE, :INLINE_CODE, :QUOTE, :DETAILS, :POLL, :IMAGE, :LINK,
    :DISCOURSE_ALT_SUFFIX, :UPLOAD_REFERENCE, :WHOLE_UPLOAD_REFERENCE, :EMOJI_SHORTCODE, :EMOJI
end
