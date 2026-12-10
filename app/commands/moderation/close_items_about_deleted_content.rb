# Closes the undecided items about content that is being deleted, so they leave
# the moderators' queue. The items stay, with their copy of what the content
# said. The actor is whoever deleted it, or the system user.
class Moderation::CloseItemsAboutDeletedContent
  include Mandate

  initialize_with :records, actor: nil

  def call
    items = ModerationItem.undecided.where(subject: records.to_a).to_a
    return if items.empty?

    items.each { |item| item.close!(state: :resolved, resolution: "deleted", actor: actor || User.system_user) }
    Moderation::NotifyModerators.()
  end
end
