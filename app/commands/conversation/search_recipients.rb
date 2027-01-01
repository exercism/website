class Conversation::SearchRecipients
  include Mandate

  LIMIT = 10

  initialize_with :user, :query

  def call
    return User.none if prefix.blank?
    return User.none unless Conversation.may_start_any?(user)

    users = User.where_starts_with(:handle, prefix).
      where.not(id: [user.id, *Conversation::UNREACHABLE_USER_IDS]).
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
