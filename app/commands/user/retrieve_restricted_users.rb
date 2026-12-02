# Approved and disabled users, for the moderation page.
class User::RetrieveRestrictedUsers
  include Mandate

  DEFAULT_PER = 50
  SORTS = %w[handle status].freeze
  LATEST_ACTION_SQL = "(SELECT MAX(created_at) FROM moderation_actions WHERE moderation_actions.user_id = users.id)".freeze

  initialize_with page: 1, per: DEFAULT_PER, sort: nil, dir: nil

  def call
    scope = User.where(moderation_status: %i[approved disabled]).select("users.*", "#{LATEST_ACTION_SQL} AS latest_action_at")
    scope = sort.in?(SORTS) ? sorted(scope) : scope.order(Arel.sql("#{LATEST_ACTION_SQL} DESC"), id: :desc)
    scope.page(page).per(per)
  end

  private
  def sorted(scope)
    direction = dir == "desc" ? :desc : :asc
    return scope.order(handle: direction) if sort == "handle"

    scope.order(moderation_status: direction, handle: :asc)
  end
end
