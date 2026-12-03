# Finds users for @mention autocomplete. It matches the start of the handle,
# which the unique index on users.handle can serve, and shows the people with
# the most reputation first.
class Forum::SearchUsers
  include Mandate

  initialize_with :query

  def call
    return User.none if prefix.blank?

    User.where("handle LIKE ?", "#{User.sanitize_sql_like(prefix)}%").
      where(disabled_at: nil).
      where.not(id: [User::SYSTEM_USER_ID, User::GHOST_USER_ID]).
      includes(:profile).
      order(reputation: :desc, handle: :asc).
      limit(LIMIT)
  end

  private
  def prefix = query.to_s.strip.delete_prefix("@").first(50)

  LIMIT = 10
  private_constant :LIMIT
end
