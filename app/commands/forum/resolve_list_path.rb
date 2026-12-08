# Works out what a thread list's path means, from the parts after /forum. The
# first part is a top-level category. If the category has areas (as Bugs and
# problems does), the next part may be one of them. In a category about
# tracks, the next part is a track's slug, or "general" for threads about no
# track, and the part after a track is one of its exercises. For example,
# %w[bugs-and-problems translation ruby bob].
#
# It returns nil for a path that names nothing, so the caller can 404. It
# doesn't check who can see the category.
class Forum::ResolveListPath
  include Mandate

  List = Data.define(:category, :track, :exercise)

  initialize_with :segments

  def call
    return unless top_category
    return List.new(category:, track: nil, exercise: nil) if track_parts.empty?
    return unless category.track_specific? && track_parts.size <= 2
    return general_list if track_parts.first == GENERAL
    return unless track
    return List.new(category:, track:, exercise: nil) if track_parts.size == 1

    List.new(category:, track:, exercise:) if exercise
  end

  private
  GENERAL = "general".freeze

  memoize
  def top_category = Forum::Category.top_level.find { |category| category.slug == segments.first }

  memoize
  def area
    slug = segments.second
    return unless slug

    top_category.subcategories.find { |category| category.slug == slug }.tap { |found| report_if_track(slug) if found }
  end

  def category = area || top_category

  # The parts after the category: the track and the exercise.
  def track_parts = segments.drop(area ? 2 : 1)

  def general_list
    report_if_track(GENERAL)
    List.new(category:, track: Forum::Thread::Filter::GENERAL, exercise: nil) if track_parts.size == 1
  end

  memoize
  def track = Track.find_by(slug: track_parts.first)

  def exercise = track.exercises.find_by(slug: track_parts.second)

  # An area's slug and "general" come where a track's slug would, so a track
  # with the same slug would have no list of its own. Forum::RESERVED_TRACK_SLUGS
  # lists these words, and a test checks every track we know of against them.
  # This tells us if a new track takes one.
  def report_if_track(word)
    return unless Track.exists?(slug: word)

    Sentry.capture_message(
      "The forum's list URL /forum/#{segments.join('/')} is ambiguous: #{word} is also a track's slug",
      level: :error, fingerprint: ["forum-ambiguous-list-path", word]
    )
  end
end
