# The latest things a user wrote, across every kind of content, newest first.
# Moderators read these to see whether a flagged post is part of a pattern.
class Moderation::RetrieveRecentContent
  include Mandate

  DEFAULT_LIMIT = 5

  initialize_with :user, limit: DEFAULT_LIMIT

  def call = latest_of_each_type.sort_by(&:created_at).reverse.first(limit)

  private
  def latest_of_each_type
    Moderation.content_classes.flat_map do |klass|
      klass.where(klass.moderation_author_column => user.id).order(id: :desc).limit(limit).to_a
    end
  end
end
