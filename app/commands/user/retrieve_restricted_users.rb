class User::RetrieveRestrictedUsers
  include Mandate

  DEFAULT_PER = 50
  SORTS = %w[handle status].freeze

  initialize_with page: 1, per: DEFAULT_PER, sort: nil, dir: nil

  def call
    scope = User.where.not(disabled_at: nil).or(User.where.not(shadow_banned_at: nil))
    scope = sort.in?(SORTS) ? sorted(scope) : scope.order(Arel.sql("#{latest_applied_sql} DESC"), id: :desc)
    scope.page(page).per(per)
  end

  private
  # Status sorts users who are both disabled and shadow banned first,
  # then disabled users, then shadow banned users.
  def sorted(scope)
    direction = dir == "desc" ? :desc : :asc
    return scope.order(handle: direction) if sort == "handle"

    scope.order(Arel.sql("disabled_at IS NULL #{direction}, shadow_banned_at IS NULL #{direction}"), handle: :asc)
  end

  def latest_applied_sql = "GREATEST(COALESCE(disabled_at, '1970-01-01'), COALESCE(shadow_banned_at, '1970-01-01'))"
end
