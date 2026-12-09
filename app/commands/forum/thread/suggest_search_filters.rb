# The quick search's autocomplete. If the last word of the text starts a filter
# ("#ruby", "@ali" or "track:py"), this lists the values that fit it, each
# with the text that replaces the word. For any other text it lists nothing.
# A category that the user can't see is never offered.
class Forum::Thread::SuggestSearchFilters
  include Mandate

  initialize_with :text, user: nil

  LIMIT = 6

  def call
    case last_word
    when /\A#([\w:-]*)\z/ then categories(::Regexp.last_match(1))
    when /\Atracks?:([\w+#.-]*)\z/i then tracks(::Regexp.last_match(1))
    when /\A@([\w.-]*)\z/ then users(::Regexp.last_match(1))
    else []
    end
  end

  private
  # Nothing is offered once the person has typed a space after the word.
  def last_word = text.to_s.match?(/\s\z/) ? "" : text.to_s.split(/\s+/).last.to_s

  def categories(typed)
    word = typed.tr(':', '/').split('/').last.to_s.downcase
    Forum::Category.visible_to(user).
      select { |category| category.slug.include?(word) || category.name.downcase.include?(word) }.
      first(LIMIT).map do |category|
        label = category.parent ? "#{category.parent.name} > #{category.name}" : category.name
        { kind: "category", label:, insert: "##{category.path_slug.tr('/', ':')}" }
      end
  end

  def tracks(typed)
    like = "%#{Track.sanitize_sql_like(typed)}%"
    matches = Track.active.where("slug ILIKE :like OR title ILIKE :like", like:).order(:title).limit(LIMIT)
    list = matches.map { |track| { kind: "track", label: track.title, insert: "track:#{track.slug}" } }
    if Forum::GENERAL_SLUG.start_with?(typed.downcase)
      list.unshift({ kind: "track", label: I18n.t("forum.general_track"), insert: "track:#{Forum::GENERAL_SLUG}" })
    end
    list.first(LIMIT)
  end

  def users(typed)
    Forum::SearchUsers.(typed).map do |found|
      { kind: "user", label: "@#{found.handle}", insert: "@#{found.handle}" }
    end
  end
end
