# A moderator disables a user. If they did it from a piece of the user's
# content, such as a forum post or a post on the moderation pages, that content
# is rejected as well, as a moderator's rejection would reject it.
class Moderation::DisableUser
  include Mandate

  initialize_with :user, :actor, reason: nil, content: nil

  def call
    Moderation::EnsureRestrictable.(user, actor)

    reject_content!
    disable!
  end

  private
  # The content is rejected first, because once its author is disabled, a new
  # status is kept for when they are enabled again.
  def reject_content!
    return unless content

    Moderation::UpdateContentStatus.(content, :rejected, actor:, reason:)
  end

  def disable! = Moderation::UpdateUserStatus.(user, :disabled, actor, reason:)
end
