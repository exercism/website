module Forum
  class ThreadLockedError < RuntimeError; end
  class PostNotInThreadError < RuntimeError; end
  class PostDeletedError < RuntimeError; end
  class PostPendingModerationError < RuntimeError; end
  class CategoryModeratorsOnlyError < RuntimeError; end
  class OpeningPostNotMovableError < RuntimeError; end
  class MoveToSameThreadError < RuntimeError; end
  class ThreadNotDeletableError < RuntimeError; end

  def self.table_name_prefix = 'forum_'

  NEW_THREAD_PERIOD = 14.days
  FEED_LENGTH = 50
  ANONYMOUS_VIEW_SALT = "forum-thread-anonymous-view-6f1c9a2e".freeze

  SEARCH_CONFIG = "english".freeze
  SEARCH_QUERY_LENGTH = 200
  SEARCH_PARTIAL_CONFIG = "simple".freeze

  def self.search_query_sql(terms)
    ApplicationRecord.sanitize_sql_array(["websearch_to_tsquery('#{SEARCH_CONFIG}', ?)", search_text(terms)])
  end

  def self.search_text(terms) = terms.to_s.squish.first(SEARCH_QUERY_LENGTH)

  RESERVED_CATEGORY_SLUGS = %w[t search new posts].freeze
  GENERAL_SLUG = "general".freeze
  RESERVED_TRACK_SLUGS = [
    GENERAL_SLUG, 'questions', 'translation', 'accessibility', 'exercises-and-content', 'content', 'account', 'other',
    'forum', 'snippets', 'representations', 'maintainer-admins', 'moderators'
  ].freeze

  THREAD_LOCALES = (LocaleConfig::SERVED - [LocaleConfig::DEFAULT]).map(&:to_s).freeze

  def self.locale_name(locale)
    name = Locale::Name.(locale)
    name.native == name.english ? name.native : "#{name.native} (#{name.english})"
  end

  def self.thread_locales_with_names
    THREAD_LOCALES.map { |code| { code:, name: locale_name(code) } }.sort_by { |locale| locale[:name].downcase }
  end

  def self.list_path_segments(category, track: nil, exercise: nil, locale: nil)
    return [] unless category

    segments = [category.parent&.slug, category.slug].compact
    return segments << locale.to_s if category.locale_specific? && locale.present?
    return segments unless category.track_specific? && track.present?

    track_slug = track.respond_to?(:slug) ? track.slug : track.to_s
    segments << track_slug
    segments << (exercise.respond_to?(:slug) ? exercise.slug : exercise.to_s) if exercise.present? && track_slug != GENERAL_SLUG
    segments
  end

  def self.moderator?(user) = !!user&.moderator? || all_access?(user)
  def self.all_access?(user) = !!user&.system?
  def self.available_to?(user) = Site::Settings.forum_enabled? || !!user&.admin?

  def self.audiences(user)
    return Forum::Category::AUDIENCES.dup if all_access?(user)

    audiences = [:everyone]
    audiences << :bootcamp if user&.bootcamp_attendee? || user&.bootcamp_mentor? || moderator?(user)
    audiences << :moderators if moderator?(user)
    audiences << :maintainer_admins if user&.maintainer_admin?
    audiences
  end
end
