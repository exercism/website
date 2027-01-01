class Forum::BuildListPathSegments
  include Mandate

  initialize_with :category, track: nil, exercise: nil, locale: nil

  def call
    return [] unless category
    return [*category_segments, locale.to_s] if language_list?
    return category_segments unless track_list?
    return [*category_segments, track_slug] if track_slug == Forum::GENERAL_SLUG || exercise.blank?

    [*category_segments, track_slug, exercise_slug]
  end

  private
  def language_list? = category.locale_specific? && locale.present?
  def track_list? = category.track_specific? && track.present?
  def category_segments = [category.parent&.slug, category.slug].compact
  def track_slug = track.respond_to?(:slug) ? track.slug : track.to_s
  def exercise_slug = exercise.respond_to?(:slug) ? exercise.slug : exercise.to_s
end
