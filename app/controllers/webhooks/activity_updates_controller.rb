# This controller listens for comments and reviews on GitHub issues and pull
# requests, for which the "Issue comments", "Pull request reviews" and
# "Pull request review comments" event types must be enabled in GitHub.
# See https://docs.github.com/en/webhooks/webhook-events-and-payloads#issue_comment
module Webhooks
  class ActivityUpdatesController < GithubBaseController
    def create
      ::Webhooks::ProcessActivityUpdate.(
        event: github_event,
        # params[:action] does not work as it is populated by Rails with the action method name
        action: request.request_parameters[:action],
        repo: params[:repository][:full_name],
        number:,
        pull_request: pull_request?,
        occurred_at:,
        received_at: Time.current
      )

      head :no_content
    end

    private
    def number = (params[:issue] || params[:pull_request])[:number]

    # GitHub sends a pull request's comments as issue_comment events, with the
    # pull request as the issue.
    def pull_request? = params[:pull_request].present? || params.dig(:issue, :pull_request).present?

    # A dismissed review keeps the time it was submitted, so its dismissal
    # counts from when it arrives.
    def occurred_at
      time = params.dig(:comment, :created_at)
      time ||= params.dig(:review, :submitted_at) if request.request_parameters[:action] == "submitted"
      time.present? ? Time.parse(time).utc : nil
    end
  end
end
