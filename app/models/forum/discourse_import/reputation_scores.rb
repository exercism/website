# Reads the reputation scores for the old Discourse topics, which were worked
# out outside the website, one JSON object per line:
#
#   {"topic_id":123,"points":{"some-username":5,"another-username":1}, ...}
#
# Each point value is a level of User::ReputationTokens::ForumHelpToken. The
# file's other keys record how the points were reached, and are ignored. A
# topic with no line gets no tokens. Without a file, no topic gets any.
class Forum::DiscourseImport::ReputationScores
  class InvalidPointsError < RuntimeError; end

  LEVELS = { 1 => :positive, 3 => :significant, 5 => :solved }.freeze

  def initialize(path)
    @levels = path.nil? ? {} : read(path)
  end

  def topic_ids = levels.keys

  # Discourse username => level, for one topic.
  def [](topic_id) = levels.fetch(topic_id, {})

  def usernames(topic_ids) = topic_ids.flat_map { |topic_id| self[topic_id].keys }.uniq

  private
  attr_reader :levels

  def read(path)
    File.foreach(path).each_with_object({}) do |line, levels|
      next if line.blank?

      row = JSON.parse(line)
      points = row.fetch("points")
      next if points.empty?

      levels[row.fetch("topic_id")] = points.to_h do |username, value|
        level = LEVELS[value]
        raise InvalidPointsError, "Topic #{row['topic_id']} gives #{username} #{value.inspect} points" if level.nil?

        [username, level]
      end.freeze
    end.freeze
  end
end
