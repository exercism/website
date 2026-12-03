class Moderation::ReviewPostsController < Moderation::BaseController
  def index
    @items_by_record = items.group_by(&:subject)
    @reporter_histories = Moderation::CountReportsByReporter.(items.filter_map(&:reporter_id))
  end

  private
  memoize
  def items = Moderation::RetrieveOpenItems.(:content).to_a
end
