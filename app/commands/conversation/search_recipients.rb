# Finds the people a user can start a conversation with, for the search on
# the messages page. It matches the start of the handle, ignoring case.
# Admins can find anyone, and super-trusted people can find each other.
class Conversation::SearchRecipients
  include Mandate

  LIMIT = 10

  initialize_with :user, :query

  def call
    return User.none if prefix.blank?
    return User.none unless Conversation.may_start_any?(user)

    users = User.where("handle ILIKE ?", "#{User.sanitize_sql_like(prefix)}%").
      where.not(id: [user.id, User::SYSTEM_USER_ID, User::GHOST_USER_ID]).
      includes(:profile).
      order(:handle).
      limit(LIMIT)
    user.admin? ? users : super_trusted(users)
  end

  private
  def prefix = query.to_s.strip.delete_prefix("@").first(50)

  def super_trusted(users)
    users.joins(:data).
      where(user_data: { has_roles: true }).
      where("user_data.roles::jsonb ?| array[:roles]", roles: Conversation::SUPER_TRUSTED_ROLES.map(&:to_s))
  end
end
