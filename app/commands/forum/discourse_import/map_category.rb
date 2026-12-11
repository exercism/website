# Works out where a Discourse topic goes: our category, and the track and
# exercise it is about. Returns nil for a topic that stays out of the import.
#
# A topic in the topic map (see Forum::DiscourseImport::TopicMap) takes its
# category, track and exercise from the map, in any category. If no track or
# exercise has the map's slug, the thread has none, and the destination lists
# the slug in slugs_not_found for the import's report.
#
# Every other topic goes by its Discourse category
# (Forum::DiscourseImport::CATEGORIES). A topic in programming/<track slug> is
# about that track. Tags fill in the rest: a tag that is a track's slug sets
# the track if the category didn't, and a tag that is one of that track's
# exercises sets the exercise. Other tags are dropped, because our forum has
# no tags.
#
# A topic that lands in a category about languages (Translation) is about the
# language of its Discourse category, if that category's slug is i18n-<locale>,
# such as i18n-pt-br for pt-BR. This applies to topics in the topic map too.
#
# The rules for Discourse categories that stay out (such as staff) and for
# categories only some people see (such as Bootcamp) apply even to topics in
# the map, so that a topic moved there after the map was made stays private.
class Forum::DiscourseImport::MapCategory
  include Mandate

  Destination = Struct.new(:category, :track, :exercise, :locale, :slugs_not_found, :translation_category, keyword_init: true)

  initialize_with :discourse_path, :tags, topic_map_entry: nil, private_message: false

  def call
    return if key.nil?
    return from_topic_map if topic_map_entry && rule_category.visible_to?(nil)

    track = rule_category.track_specific? ? self.track : nil
    Destination.new(
      category: rule_category, track:, exercise: track && exercise(track), locale: locale_for(rule_category), slugs_not_found: [],
      translation_category: translation_category?
    )
  end

  private
  def from_topic_map
    entry = topic_map_entry
    category = Forum::Category.find(entry.category_key)
    track = Track.find_by(slug: entry.track_slug) if entry.track_slug
    exercise = track.exercises.find_by(slug: entry.exercise_slug) if track && entry.exercise_slug

    slugs_not_found = []
    slugs_not_found << "track #{entry.track_slug}" if entry.track_slug && track.nil?
    slugs_not_found << "exercise #{entry.track_slug}/#{entry.exercise_slug}" if entry.exercise_slug && exercise.nil?

    Destination.new(category:, track:, exercise:, locale: locale_for(category), slugs_not_found:,
      translation_category: translation_category?)
  end

  def translation_category? = !private_message && Forum::DiscourseImport.translation_category?(discourse_path)

  def locale_for(category)
    return unless category.locale_specific? && !private_message

    slug = discourse_path.split("/").last.to_s
    return unless slug.start_with?("i18n-")

    Forum::THREAD_LOCALES.find { |locale| locale.casecmp?(slug.delete_prefix("i18n-")) }
  end

  memoize
  def key
    return Forum::DiscourseImport::PRIVATE_MESSAGES_CATEGORY if private_message

    destination = Forum::DiscourseImport.destination_key(discourse_path)
    raise Forum::DiscourseImport::UnmappedCategoriesError, discourse_path if destination == :unmapped

    destination
  end

  memoize
  def rule_category
    Forum::Category.find_by(key:) || raise(Forum::DiscourseImport::UnmappedCategoriesError, "No category #{key}")
  end

  memoize
  def track
    slugs = []
    slugs << discourse_path.split("/", 2).last if !private_message && Forum::DiscourseImport.track_category?(discourse_path)
    slugs.concat(tags)
    slugs.lazy.filter_map { |slug| Track.find_by(slug:) }.first
  end

  def exercise(track) = track.exercises.where(slug: tags).first
end
