# Users in purgatory, with the longest-waiting first.
class Moderation::RetrieveUsersInPurgatory
  include Mandate

  DEFAULT_LIMIT = 50
  ENTERED_SQL = <<~SQL.squish.freeze
    (SELECT MAX(created_at) FROM moderation_actions
     WHERE moderation_actions.user_id = users.id AND moderation_actions.action = 'purgatory')
  SQL

  initialize_with limit: DEFAULT_LIMIT

  def call
    User.in_purgatory.
      includes(:profile).
      select("users.*", "#{ENTERED_SQL} AS entered_at").
      order(Arel.sql("entered_at ASC NULLS LAST"), id: :asc).
      limit(limit)
  end
end
