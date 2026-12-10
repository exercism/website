# The two lists on the "Users to check" page: users in purgatory, and flagged users who aren't in purgatory.
# It takes the users in purgatory and the open review items about users.
# What it loads about the users (their counts, recent writing, history and reporters) takes
# the same number of queries however many users there are. Each user's trust level is still worked out on its own.
class Moderation::SerializeUsersToCheck
  include Mandate

  NUM_ACTIONS = 5

  initialize_with :users_in_purgatory, :items, moderator: Mandate::NO_DEFAULT

  def call
    {
      in_purgatory: users_in_purgatory.map { |user| serialize_user_in_purgatory(user) },
      flagged: flagged_items.map { |item| serialize_flagged_user(item) }
    }
  end

  private
  def serialize_user_in_purgatory(user)
    serialize_user(user, since: user[:entered_at], items: items_by_user_id.fetch(user.id, []))
  end

  def serialize_flagged_user(item)
    serialize_user(item.user, since: item.created_at, items: [item], dismissable_item: item)
  end

  def serialize_user(user, since:, items:, dismissable_item: nil)
    Moderation::SerializeUserToCheck.(
      user,
      since:,
      dismissable_item:,
      reasons: items.map { |item| reasons_by_id.fetch(item.id) },
      content_counts: content_counts.fetch(user.id),
      recent_content: recent_content.fetch(user.id) - items.map(&:record),
      actions: actions_by_user_id.fetch(user.id, []).first(NUM_ACTIONS)
    )
  end

  memoize
  def actions_by_user_id
    ModerationAction.where(user_id: users.map(&:id)).includes(:actor, :user).order(id: :desc).group_by(&:user_id)
  end

  memoize
  def flagged_items = items.reject { |item| item.user.in_purgatory? }

  memoize
  def items_by_user_id = items.group_by(&:user_id)

  memoize
  def reasons_by_id = Moderation::SerializeReviewItems.(items).index_by { |reason| reason[:id] }

  memoize
  def content_counts = Moderation::CountContentByType.(users)

  memoize
  def recent_content = Moderation::RetrieveRecentContent.(users, moderator:)

  memoize
  def users = (users_in_purgatory + flagged_items.map(&:user)).uniq
end
