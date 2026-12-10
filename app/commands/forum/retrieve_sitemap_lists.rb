# The thread lists a signed-out visitor can see that have threads in them,
# each with when a thread in it last had a post, for the forum's sitemap.
# Each is [category, track, exercise, last_posted_at], where a nil category is
# the list of all threads, and a track of Forum::GENERAL_SLUG is the list of
# threads about no track. A thread in an area is in its parent's lists too,
# such as /forum/support/ruby for a Translation thread about Ruby.
class Forum::RetrieveSitemapLists
  include Mandate

  def call
    lists = {}

    last_posted_ats.each do |(category, track_id, exercise_id), last_posted_at|
      track = tracks[track_id]
      exercise = exercises[exercise_id]

      list_keys(category, track, exercise).each { |key| lists[key] = [lists[key], last_posted_at].compact.max }
    end

    lists.map { |key, last_posted_at| [*key, last_posted_at] }
  end

  private
  def list_keys(category, track, exercise)
    [nil, *category.parent, category].flat_map do |list_category|
      next [[nil, nil, nil]] if list_category.nil?
      next [[list_category, nil, nil]] unless list_category.track_specific?

      [
        [list_category, nil, nil],
        [list_category, track || Forum::GENERAL_SLUG, nil],
        ([list_category, track, exercise] if track && exercise)
      ].compact
    end.uniq
  end

  memoize
  def last_posted_ats
    Forum::Thread.listed_for(nil).group(:category, :track_id, :exercise_id).maximum(:last_posted_at)
  end

  memoize
  def tracks = Track.where(id: last_posted_ats.keys.map(&:second).compact.uniq).index_by(&:id)

  memoize
  def exercises = Exercise.where(id: last_posted_ats.keys.map(&:third).compact.uniq).index_by(&:id)
end
