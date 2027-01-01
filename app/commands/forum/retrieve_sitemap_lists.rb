class Forum::RetrieveSitemapLists
  include Mandate

  def call
    lists = {}

    last_posted_ats.each do |(category, track_id, exercise_id, locale), last_posted_at|
      track = tracks[track_id]
      exercise = exercises[exercise_id]

      list_keys(category, track, exercise, locale).each { |key| lists[key] = [lists[key], last_posted_at].compact.max }
    end

    lists.map { |key, last_posted_at| [*key, last_posted_at] }
  end

  private
  def list_keys(category, track, exercise, locale)
    [nil, *category.parent, category].flat_map do |list_category|
      next [[nil, nil, nil, nil]] if list_category.nil?
      next [[list_category, nil, nil, nil], ([list_category, nil, nil, locale] if locale)].compact if list_category.locale_specific?
      next [[list_category, nil, nil, nil]] unless list_category.track_specific?

      [
        [list_category, nil, nil, nil],
        [list_category, track || Forum::GENERAL_SLUG, nil, nil],
        ([list_category, track, exercise, nil] if track && exercise)
      ].compact
    end.uniq
  end

  memoize
  def last_posted_ats
    Forum::Thread.listed_for(nil).group(:category, :track_id, :exercise_id, :locale).maximum(:last_posted_at)
  end

  memoize
  def tracks = Track.where(id: last_posted_ats.keys.map(&:second).compact.uniq).index_by(&:id)

  memoize
  def exercises = Exercise.where(id: last_posted_ats.keys.map(&:third).compact.uniq).index_by(&:id)
end
