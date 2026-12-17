# Disabled users, for the moderation page. Without a sort, the latest decisions come first.
class Moderation::RetrieveDisabledUsers
  include Mandate

  DEFAULT_PER = 50
  LATEST_ACTION_SQL = "(SELECT MAX(created_at) FROM moderation_actions WHERE moderation_actions.user_id = users.id)".freeze

  initialize_with page: 1, per: DEFAULT_PER, sort: nil, dir: nil, criteria: nil

  def call = ordered_users.page(page).per(per)

  private
  def ordered_users
    return users.order(handle: direction) if sorting_by_handle?
    return users.order(Arel.sql("#{LATEST_ACTION_SQL} #{direction.to_s.upcase}"), id: direction) if sorting_by_date?

    users.order(Arel.sql("#{LATEST_ACTION_SQL} DESC"), id: :desc)
  end

  def sorting_by_handle? = sort == "handle"
  def sorting_by_date? = sort == "date"
  def direction = dir == "desc" ? :desc : :asc

  # Each word has to be somewhere in the handle or the name.
  memoize
  def users
    criteria.to_s.split.reduce(disabled_users) do |matches, word|
      matches.where("users.handle ILIKE :like OR users.name ILIKE :like", like: "%#{User.sanitize_sql_like(word)}%")
    end
  end

  def disabled_users
    User.where(moderation_status: :disabled).includes(:profile).select("users.*", "#{LATEST_ACTION_SQL} AS latest_action_at")
  end
end
