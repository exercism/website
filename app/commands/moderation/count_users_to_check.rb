# Counts the users who need a moderator's decision: users in purgatory,
# and users with an open review item. This is one query.
class Moderation::CountUsersToCheck
  include Mandate

  def call = users_to_check.count

  private
  def users_to_check = User.in_purgatory.or(User.where(id: user_ids_with_open_items))
  def user_ids_with_open_items = ModerationItem.open_items.for_users.select(:user_id)
end
