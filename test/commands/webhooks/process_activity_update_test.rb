require "test_helper"

class Webhooks::ProcessActivityUpdateTest < ActiveSupport::TestCase
  {
    "issue_comment" => %w[created],
    "pull_request_review" => %w[submitted dismissed],
    "pull_request_review_comment" => %w[created]
  }.each do |event, actions|
    actions.each do |action|
      test "queues the activity for #{event} #{action}" do
        received_at = Time.current

        assert_enqueued_with(job: RecordGithubActivityJob, args: [{
          repo: "exercism/ruby", number: 5, pull_request: true, occurred_at: nil, received_at:
        }]) do
          Webhooks::ProcessActivityUpdate.(
            event:, action:, repo: "exercism/ruby", number: 5, pull_request: true, occurred_at: nil, received_at:
          )
        end
      end
    end
  end

  [%w[issue_comment edited], %w[issue_comment deleted], %w[pull_request_review edited],
   %w[pull_request_review_comment edited], %w[check_run completed]].each do |event, action|
    test "ignores #{event} #{action}" do
      assert_no_enqueued_jobs only: RecordGithubActivityJob do
        Webhooks::ProcessActivityUpdate.(
          event:, action:, repo: "exercism/ruby", number: 5, pull_request: false, occurred_at: nil, received_at: Time.current
        )
      end
    end
  end
end
