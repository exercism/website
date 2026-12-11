# Turns the shortcodes in plain text into what they stand for: ":rocket:"
# into 🚀, and ":lang-ruby:" into Ruby's icon. Unknown shortcodes stay as
# text, and so do ones inside other text, as in "Foo::x::Bar". Discourse wrote
# a skin tone after the name, as in ":wave:t2:", and that works too.
#
# As :html, the result is escaped HTML with each track's icon as an <img>.
# As :text, track icons are dropped, for places that only take plain text,
# such as the page's <title>.
class Markdown::ReplaceShortcodes
  include Mandate

  initialize_with :text, as: :html

  def call
    source = text.to_s
    replaced = +""
    position = 0
    source.scan(RUN) do
      match = ::Regexp.last_match
      replaced << output(source[position...match.begin(0)]) << replace_run(match[0])
      position = match.end(0)
    end
    replaced << output(source[position..])
    as == :text ? replaced.gsub(/[ \t]{2,}/, " ").strip : replaced
  end

  private
  def replace_run(run)
    run.gsub(SHORTCODE) do |shortcode|
      name, tone = ::Regexp.last_match.captures
      replacement(name, tone) || output(shortcode)
    end
  end

  def replacement(name, tone)
    return language_icon(name.delete_prefix("lang-")) if name.start_with?("lang-")

    emoji = EMOJI[name]
    return unless emoji

    output(tone ? with_skin_tone(emoji, tone) : emoji)
  end

  def language_icon(slug)
    track = language_icons[slug]
    return unless track
    return "" if as == :text

    title = ERB::Util.html_escape(track[:title])
    %(<img src="#{ERB::Util.html_escape(track[:icon_url])}" alt="#{title}" title="#{title}" class="lang-icon">)
  end

  # The skin tone goes straight after the first character, so it applies to the
  # person in a sequence such as 🤦‍♂️.
  def with_skin_tone(emoji, tone)
    first, *rest = emoji.delete("\u{FE0F}").chars
    [first, SKIN_TONES[tone], *rest].join
  end

  def output(string) = as == :text ? string : ERB::Util.html_escape(string).to_str

  memoize
  def language_icons = Markdown::RetrieveLanguageIcons.()

  EMOJI = JSON.parse(Rails.root.join("config", "emoji.json").read).fetch("emoji").freeze
  SKIN_TONES = { "t2" => "\u{1F3FB}", "t3" => "\u{1F3FC}", "t4" => "\u{1F3FD}", "t5" => "\u{1F3FE}", "t6" => "\u{1F3FF}" }.freeze
  SHORTCODE = /:([a-z0-9_+-]+):(?:(t[2-6]):)?/
  # A run of shortcodes written next to each other, as in ":tada::rocket:".
  RUN = /(?<![\w:])(?:#{SHORTCODE.source})+(?!\w)/
  private_constant :EMOJI, :SKIN_TONES, :SHORTCODE, :RUN
end
