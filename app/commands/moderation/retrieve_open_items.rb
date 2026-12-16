# The open review items a moderator has to decide on, oldest first.
# Pass :users for items about a user, or :content for items about something a user wrote.
# Items about records the moderator can't open are left out (see ModerationItem.readable_by).
class Moderation::RetrieveOpenItems
  include Mandate

  DEFAULT_LIMIT = 200

  initialize_with :about, moderator: Mandate::NO_DEFAULT, limit: DEFAULT_LIMIT

  def call = items.includes(:subject, :record, user: :profile, reporter: :profile).order(:id).limit(limit)

  private
  def items
    open_items = ModerationItem.open_items.readable_by(moderator)
    about == :users ? open_items.for_users : open_items.for_content
  end
end
