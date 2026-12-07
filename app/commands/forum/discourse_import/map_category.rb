# Works out where a Discourse topic goes: our category, and the track and
# exercise it is about. Forum::DiscourseImport::CATEGORIES sets the category.
# A topic in programming/<track slug> is about that track. Tags fill in the
# rest: a tag that is a track's slug sets the track if the category didn't,
# a tag that is one of that track's exercises sets the exercise, and some
# tags pick an area of Building Exercism. Other tags are dropped, because our
# forum has no tags. Returns nil for a topic that stays out of the import.
class Forum::DiscourseImport::MapCategory
  include Mandate

  Destination = Struct.new(:category, :track, :exercise, keyword_init: true)

  initialize_with :discourse_path, :tags, private_message: false

  def call
    return if path.nil?

    category = Forum::Category.from_path(area_path || path)
    raise Forum::DiscourseImport::UnmappedCategoriesError, "No category #{path}" unless category

    track = category.track_specific? ? self.track : nil
    Destination.new(category:, track:, exercise: track && exercise(track))
  end

  private
  memoize
  def path
    return Forum::DiscourseImport::PRIVATE_MESSAGES_CATEGORY if private_message

    destination = Forum::DiscourseImport.destination_path(discourse_path)
    raise Forum::DiscourseImport::UnmappedCategoriesError, discourse_path if destination == :unmapped

    destination
  end

  def area_path
    return unless path == "building-exercism"

    tags.lazy.filter_map { |tag| Forum::DiscourseImport::BUILDING_AREA_TAGS[tag] }.first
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
