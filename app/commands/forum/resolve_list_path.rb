# Works out what a thread list's path means, from the parts after /forum. The
# first part is a top-level category. If the category has areas (as Bugs and
# problems does), the next part may be one of them. In a category about
# tracks, the next part is a track's slug, or "general" for threads about no
# track, and the part after a track is one of its exercises. For example,
# %w[support exercises-and-content ruby bob]. In a category about languages,
# the next part is a locale, as in %w[support translation pt-BR].
#
# It returns nil for a path that names nothing, so the caller can 404. It
# doesn't check who can see the category. A list found by an area's old slug
# has old_slug set, so the caller can redirect to the list's current URL.
class Forum::ResolveListPath
  include Mandate

  List = Data.define(:category, :track, :exercise, :locale, :old_slug) do
    def initialize(category:, track: nil, exercise: nil, locale: nil, old_slug: false)
      super
    end
  end

  initialize_with :segments

  def call
    return unless top_category
    return list if track_parts.empty?
    return locale_list if category.locale_specific?
    return unless category.track_specific? && track_parts.size <= 2
    return general_list if track_parts.first == Forum::GENERAL_SLUG
    return unless track
    return list(track:) if track_parts.size == 1

    list(track:, exercise:) if exercise
  end

  private
  memoize
  def top_category = Forum::Category.top_level.find { |category| category.slug == segments.first }

  memoize
  def area
    slug = segments.second
    return unless slug

    top_category.subcategories.find { |category| category.slug?(slug) }.tap { |found| report_if_track(slug) if found }
  end

  def list(**) = List.new(category:, old_slug: area.present? && area.slug != segments.second, **)

  def locale_list
    locale = Forum::THREAD_LOCALES.find { |code| code == track_parts.first }
    list(locale:) if locale && track_parts.size == 1
  end

  def category = area || top_category

  # The parts after the category: the track and the exercise.
  def track_parts = segments.drop(area ? 2 : 1)

  def general_list
    report_if_track(Forum::GENERAL_SLUG)
    list(track: Forum::Thread::Filter::GENERAL) if track_parts.size == 1
  end

  memoize
  def track = Track.active.find_by(slug: track_parts.first)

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
