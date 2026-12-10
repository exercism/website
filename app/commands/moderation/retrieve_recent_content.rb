# The latest things each of these users wrote, across every kind of content, newest first,
# leaving out what the moderator can't open (see Moderatable.moderation_unreadable_by).
# Moderators read these to see whether a flagged post is part of a pattern.
# It runs one query for each kind of content, however many users there are.
# Returns a hash of user id to that user's records.
class Moderation::RetrieveRecentContent
  include Mandate

  DEFAULT_LIMIT = 5

  initialize_with :users, moderator: Mandate::NO_DEFAULT, limit: DEFAULT_LIMIT

  def call
    user_ids.index_with do |user_id|
      latest_by_author.fetch(user_id, []).sort_by(&:created_at).reverse.first(limit)
    end
  end

  private
  # Each kind of content numbers every author's records from the newest, and keeps the first few.
  def latest_of(klass)
    column = klass.moderation_author_column
    records = klass.where(column => user_ids)
    unreadable = klass.moderation_unreadable_by(moderator)
    records = records.where.not(id: unreadable.select(:id)) if unreadable
    ranked = records.
      select("#{klass.table_name}.*", "ROW_NUMBER() OVER (PARTITION BY #{column} ORDER BY id DESC) AS recency")

    klass.from(ranked, klass.table_name).where(recency: ..limit).to_a
  end

  memoize
  def latest_by_author = Moderation.content_classes.flat_map { |klass| latest_of(klass) }.group_by(&:moderation_author_id)

  memoize
  def user_ids = users.map(&:id).uniq
end
