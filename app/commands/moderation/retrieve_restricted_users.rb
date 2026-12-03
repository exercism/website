# Approved and disabled users, for the moderation page.
class Moderation::RetrieveRestrictedUsers
  include Mandate

  DEFAULT_PER = 50
  SORTS = %w[handle status].freeze
  LATEST_ACTION_SQL = "(SELECT MAX(created_at) FROM moderation_actions WHERE moderation_actions.user_id = users.id)".freeze

  initialize_with page: 1, per: DEFAULT_PER, sort: nil, dir: nil

  def call = ordered_users.page(page).per(per)

  private
  def ordered_users
    return sorted_users if sort.in?(SORTS)

    users.order(Arel.sql("#{LATEST_ACTION_SQL} DESC"), id: :desc)
  end

  def sorted_users
    return users.order(handle: direction) if sorting_by_handle?

    users.order(moderation_status: direction, handle: :asc)
  end

  def sorting_by_handle? = sort == "handle"
  def direction = dir == "desc" ? :desc : :asc

  memoize
  def users = User.where(moderation_status: %i[approved disabled]).select("users.*", "#{LATEST_ACTION_SQL} AS latest_action_at")
end
