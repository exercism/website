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

  # A thread is "new" to a signed-in user for this long after it was created,
  # until they first read it.
  NEW_THREAD_PERIOD = 14.days

  # How many threads or posts an RSS feed lists (see Forum::FeedsController).
  FEED_LENGTH = 50

  # Anonymous thread views are counted once per IP address. The address is
  # hashed with this salt, so the raw IP is never stored.
  ANONYMOUS_VIEW_SALT = "forum-thread-anonymous-view-6f1c9a2e".freeze

  # The text search configuration behind the forum's search. Its stemming makes
  # "loops" find "loop", and its stopword list leaves out only English filler
  # words, so the names of languages such as "go", "c", "r" and "d" are kept.
  SEARCH_CONFIG = "english".freeze
  SEARCH_QUERY_LENGTH = 200

  # The configuration that matches the start of a word. It doesn't stem, so
  # "programmin" finds "programming", which "english" stores as "program".
  SEARCH_PARTIAL_CONFIG = "simple".freeze

  # The SQL that turns what someone typed into a search query, for the
  # search_vector columns.
  def self.search_query_sql(terms)
    ApplicationRecord.sanitize_sql_array(["websearch_to_tsquery('#{SEARCH_CONFIG}', ?)", search_text(terms)])
  end

  def self.search_text(terms) = terms.to_s.squish.first(SEARCH_QUERY_LENGTH)

  # A thread list's URL is /forum/<category>, then the area of a category with
  # areas, then the track (or "general" for threads about no track), then the
  # exercise. For example, /forum/support/exercises-and-content/ruby/bob. In a
  # category about languages, the language's code comes where the track would,
  # as in /forum/support/translation/pt-BR.
  # Forum::ResolveListPath reads these URLs. Each word below has its own
  # meaning where it stands, so a category or track with that slug could never
  # be listed. test/models/forum/reserved_slugs_test.rb checks the categories
  # and tracks against them.
  #
  # The forum's own routes, which come where a category's slug would.
  RESERVED_CATEGORY_SLUGS = %w[t search new posts].freeze

  # The word that stands for "about no track" where a track's slug would be:
  # in a list's URL (/forum/programming/general) and in a search (track:general).
  GENERAL_SLUG = "general".freeze

  # The words that come where a track's slug would: "general" and the areas'
  # slugs.
  RESERVED_TRACK_SLUGS = [
    GENERAL_SLUG, 'questions', 'translation', 'accessibility', 'exercises-and-content', 'content', 'account', 'other',
    'forum', 'snippets', 'representations', 'maintainer-admins', 'moderators'
  ].freeze

  # The languages a Translation thread can be about: every locale the website
  # is served in (config/i18n.json), apart from English, which everything is
  # translated from.
  THREAD_LOCALES = (LocaleConfig::SERVED - [LocaleConfig::DEFAULT]).map(&:to_s).freeze

  # A Translation thread's language, by the name its translators use, with the
  # English name for everyone else, such as "Deutsch (German)".
  def self.locale_name(locale)
    name = Locale::Name.(locale)
    name.native == name.english ? name.native : "#{name.native} (#{name.english})"
  end

  # Each locale a Translation thread can be about, with its name, in the order
  # of their names.
  def self.thread_locales_with_names
    THREAD_LOCALES.map { |code| { code:, name: locale_name(code) } }.sort_by { |locale| locale[:name].downcase }
  end

  # The parts of a thread list's path below /forum. The track is a Track,
  # Forum::Thread::Filter::GENERAL or a slug, and the exercise is an Exercise
  # or a slug. They only apply to a category about tracks, and an exercise
  # needs a track. The locale only applies to a category about languages.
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

  # The forum's moderators can see deleted content and the Moderators
  # category, edit and delete anyone's posts, post and edit in locked threads, and mark
  # any thread's resolution. This is access, so it comes from the moderator
  # role (see User::Roles), and is kept in this one place so that it is easy to
  # change.
  def self.moderator?(user) = !!user&.moderator? || all_access?(user)

  # Exercism's own automation acts as the system user (exercism-agent), and it
  # needs to read and look after every part of the forum, whatever roles the
  # account has.
  def self.all_access?(user) = !!user&.system?

  # Until the forum opens (Site::Settings.forum_enabled?), it is only there
  # for admins to check, and everyone else gets a 404.
  def self.available_to?(user) = Site::Settings.forum_enabled? || !!user&.admin?

  # The audiences of the categories the user can see (see
  # Forum::Category#audience). Everyone sees the categories for everyone. The
  # bootcamp's attendees and mentors see the Bootcamp category, as the
  # bootcamp_attendees and bootcamp_mentors groups did on Discourse, and so do
  # moderators. Moderators and maintainer admins each have their own category,
  # and admins are both. A moderator who isn't a maintainer admin can't see the
  # maintainer admins' category. The system user sees every category.
  def self.audiences(user)
    return Forum::Category::AUDIENCES.dup if all_access?(user)

    audiences = [:everyone]
    audiences << :bootcamp if user&.bootcamp_attendee? || user&.bootcamp_mentor? || moderator?(user)
    audiences << :moderators if moderator?(user)
    audiences << :maintainer_admins if user&.maintainer_admin?
    audiences
  end
end
