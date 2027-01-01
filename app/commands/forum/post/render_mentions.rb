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
    return %(<strong class="mention">#{text}</strong>) unless user.profile

    %(<a href="#{ERB::Util.html_escape(Exercism::Routes.profile_url(user))}" class="mention">#{text}</a>)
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

  # Skip an @ in an email address (bob@example.com) or straight after other text, such as a@bob.
  MENTION = /(?<![\w@.-])@([a-zA-Z0-9-]+)(?![a-zA-Z0-9-])/
  SKIPPED_ELEMENTS = %w[a code pre].freeze
  private_constant :MENTION, :SKIPPED_ELEMENTS
end
