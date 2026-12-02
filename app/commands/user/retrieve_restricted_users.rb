class User::RetrieveRestrictedUsers
  include Mandate

  DEFAULT_PER = 50
  SORTS = %w[handle status].freeze
  LATEST_ACTION_SQL = "(SELECT MAX(created_at) FROM moderation_actions WHERE moderation_actions.user_id = users.id)".freeze

  initialize_with page: 1, per: DEFAULT_PER, sort: nil, dir: nil

  def call
    scope = User.where.not(moderation_status: :none).select("users.*", "#{LATEST_ACTION_SQL} AS latest_action_at")
    scope = sort.in?(SORTS) ? sorted(scope) : by_default(scope)
    scope.page(page).per(per)
  end

  private
  def by_default(scope)
    pending = User.moderation_statuses.fetch("pending")
    scope.order(Arel.sql("users.moderation_status = #{pending} DESC, #{LATEST_ACTION_SQL} DESC"), id: :desc)
  end

  # Status sorts by strictness: pending, then shadow banned, then disabled.
  def sorted(scope)
    direction = dir == "desc" ? :desc : :asc
    return scope.order(handle: direction) if sort == "handle"

    scope.order(moderation_status: direction, handle: :asc)
  end
end
