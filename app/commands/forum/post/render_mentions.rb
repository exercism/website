# Turns each @handle of a real user in rendered post HTML into a mention.
# "@iHiD" becomes <a href="https://exercism.org/profiles/iHiD" class="mention">@iHiD</a>
# if iHiD has a public profile, or <strong class="mention" title="...">@iHiD</strong> if not.
# Unknown handles stay as plain text. Mentions in code, in links and in email
# addresses are left alone.
class Forum::Post::RenderMentions
  include Mandate

  initialize_with :html

  def call
    return html unless html.to_s.include?("@")
    return html if users.empty?

    candidates.each { |node| replace_mentions!(node) }
    fragment.to_s
  end

  private
  def replace_mentions!(node)
    return unless node.content.match?(MENTION)

    escaped = ERB::Util.html_escape(node.content).to_str
    node.replace(escaped.gsub(MENTION) { |match| render_mention(match) })
  end

  def render_mention(match)
    user = users[match[1..].downcase]
    return match unless user

    text = "@#{ERB::Util.html_escape(user.handle)}"
    return render_unlinked_mention(text) unless user.profile

    %(<a href="#{ERB::Util.html_escape(Exercism::Routes.profile_url(user))}" class="mention">#{text}</a>)
  end

  def render_unlinked_mention(text)
    title = "#{text} doesn't have a public profile, but they've been notified of this mention."
    %(<strong class="mention" title="#{title}">#{text}</strong>)
  end

  memoize
  def users
    handles = candidates.flat_map { |node| node.content.scan(MENTION) }.flatten.map(&:downcase).uniq
    return {} if handles.empty?

    Forum::Post::RetrieveMentionableUsers.(handles).includes(:profile).index_by { |user| user.handle.downcase }
  end

  memoize
  def candidates
    fragment.xpath(".//text()").select do |node|
      node.content.include?("@") && node.ancestors.none? { |ancestor| SKIPPED_ELEMENTS.include?(ancestor.name) }
    end
  end

  memoize
  def fragment = Loofah.fragment(html)

  # The lookbehind skips email addresses (bob@example.com) and handles glued to other text.
  MENTION = /(?<![\w@.-])@([a-zA-Z0-9-]+)(?![a-zA-Z0-9-])/
  SKIPPED_ELEMENTS = %w[a code pre].freeze
  private_constant :MENTION, :SKIPPED_ELEMENTS
end
