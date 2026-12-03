class Moderation::ReviewUsersController < Moderation::BaseController
  def index
    @purgatory_users = Moderation::RetrieveUsersInPurgatory.().to_a
    @actions_by_user = ModerationAction.where(user_id: @purgatory_users.map(&:id) + items.map(&:user_id)).
      includes(:actor).order(id: :desc).group_by(&:user_id)
    @items_by_user = items.group_by(&:user_id)
    @flagged_user_items = items.reject { |item| item.user.in_purgatory? }
    @reporter_histories = Moderation::CountReportsByReporter.(items.filter_map(&:reporter_id))
  end

  private
  memoize
  def items = Moderation::RetrieveOpenItems.(:users).to_a
end
