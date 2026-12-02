# Their content stays in the database, and the visibility rules hide it from everyone else.
class Moderation::DisableUser
  include Mandate

  initialize_with :user, :actor, reason: nil

  def call
    User::SetModerationStatus.(user, :disabled, actor, reason:)

    ModerationItem.open_items.where(user:).find_each { |item| item.close!(state: :resolved, actor:, resolution: "disabled") }
  end
end
