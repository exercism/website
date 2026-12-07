# Finds users for @mention autocomplete. It matches the start of the handle,
# ignoring case, and shows the people with the most reputation first.
class Forum::SearchUsers
  include Mandate

  initialize_with :query

  def call
    return User.none if prefix.blank?

    User.where("handle ILIKE ?", "#{User.sanitize_sql_like(prefix)}%").
      where.not(moderation_status: :disabled).
      where.not(id: User::GHOST_USER_ID).
      includes(:profile).
      order(reputation: :desc, handle: :asc).
      limit(LIMIT)
  end

  private
  def prefix = query.to_s.strip.delete_prefix("@").first(50)

  LIMIT = 10
  private_constant :LIMIT
end
