# Counts the tags people watched or muted on Discourse (its tag_users), for
# the import's report. Our forum has no tags. A thread names a track and an
# exercise in their place (see MapCategory), and nobody can watch a track or
# an exercise yet, so these aren't imported. The counts say what they would
# become:
#
#   { watching: { tracks: 120, exercises: 4, other: 30 },
#     watching_first_post: { ... }, muted: { ... },
#     tags: [{ name: "ruby", level: 3, count: 50, becomes: "track" }] }
#
# A tag is a track if a track has its slug, and an exercise if an exercise
# has it.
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
