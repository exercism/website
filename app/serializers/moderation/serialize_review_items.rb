class Moderation::SerializeReviewItems
  include Mandate

  initialize_with :items

  def call
    items.map do |item|
      Moderation::SerializeReviewItem.(item, reporter_history: reporter_histories[item.reporter_id])
    end
  end

  private
  memoize
  def reporter_histories = Moderation::CountReportsByReporter.(items.filter_map(&:reporter_id))
end
