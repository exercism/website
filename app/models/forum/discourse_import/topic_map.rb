# Reads the topic map (see Forum::DiscourseImport::TOPIC_MAP_PATH) and gives
# the entry for a Discourse topic id, or nil if the topic isn't in it.
class Forum::DiscourseImport::TopicMap
  Entry = Struct.new(:category_key, :track_slug, :exercise_slug, keyword_init: true)

  def initialize(path = Forum::DiscourseImport::TOPIC_MAP_PATH)
    @entries = File.foreach(path).each_with_object({}) do |line, entries|
      next if line.blank?

      row = JSON.parse(line)
      entries[row.fetch("id")] = Entry.new(
        category_key: row.fetch("category"), track_slug: row["track"].presence, exercise_slug: row["exercise"].presence
      )
    end.freeze
  end

  delegate :[], to: :entries

  def category_keys = entries.values.map(&:category_key).uniq

  private
  attr_reader :entries
end
