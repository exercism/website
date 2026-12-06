# Counts the posts that wait for a moderator's decision. This is one query.
class Moderation::CountPostsToCheck
  include Mandate

  def call = ModerationItem.open_items.for_content.count
end
