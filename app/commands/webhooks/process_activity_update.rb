class Webhooks::ProcessActivityUpdate
  include Mandate

  ACTIONS = {
    "issue_comment" => %w[created],
    "pull_request_review" => %w[submitted dismissed],
    "pull_request_review_comment" => %w[created]
  }.freeze

  initialize_with params: Mandate::KWARGS

  def call
    return unless ACTIONS.fetch(params[:event], []).include?(params[:action])

    RecordGithubActivityJob.perform_later(**params.except(:event, :action))
  end
end
