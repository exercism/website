# Counts the posts that wait for a moderator's decision. This is one query.
class Moderation::CountPostsToCheck
  include Mandate

  initialize_with :moderator

  def call = ModerationItem.open_items.for_content.readable_by(moderator).count
end
