class Forum::DiscourseImport::CountTagUsers
  include Mandate

  initialize_with :source

  def call
    totals = LEVELS.values.index_with { { tracks: 0, exercises: 0, other: 0 } }
    tags = rows.filter_map do |row|
      level = LEVELS[row[:notification_level]]
      next if level.nil?

      becomes = kind(row[:name])
      totals[level][TOTALS[becomes]] += row[:count]
      { name: row[:name], level:, count: row[:count], becomes: }
    end
    totals.merge(tags:)
  end

  private
  memoize
  def rows = source.tag_user_counts

  def kind(name)
    return :track if track_slugs.include?(name)
    return :exercise if exercise_slugs.include?(name)

    :other
  end

  memoize
  def track_slugs = Track.where(slug: rows.pluck(:name)).pluck(:slug).to_set

  memoize
  def exercise_slugs = Exercise.where(slug: rows.pluck(:name)).distinct.pluck(:slug).to_set

  LEVELS = {
    Forum::DiscourseImport::WATCHING_LEVEL => :watching,
    Forum::DiscourseImport::WATCHING_FIRST_POST_LEVEL => :watching_first_post,
    Forum::DiscourseImport::MUTED_LEVEL => :muted
  }.freeze
  TOTALS = { track: :tracks, exercise: :exercises, other: :other }.freeze
  private_constant :LEVELS, :TOTALS
end
