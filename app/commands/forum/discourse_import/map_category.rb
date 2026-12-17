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

    destination = Forum::DiscourseImport::DetermineDestinationKey.(discourse_path)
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
