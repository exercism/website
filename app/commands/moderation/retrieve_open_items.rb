# The open review items a moderator has to decide on, oldest first.
# Pass :users for items about a user, or :content for items about something a user wrote.
class Moderation::RetrieveOpenItems
  include Mandate

  DEFAULT_LIMIT = 200

  initialize_with :about, limit: DEFAULT_LIMIT

  def call = items.includes(:subject, :record, :user, :reporter).order(:id).limit(limit)

  private
  def items
    return ModerationItem.open_items.for_users if about == :users

    ModerationItem.open_items.for_content
  end
end
