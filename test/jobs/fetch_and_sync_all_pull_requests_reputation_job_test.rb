require "test_helper"

class FetchAndSyncAllPullRequestsReputationJobTest < ActiveJob::TestCase
  test "syncs changed pull requests" do
    freeze_time do
      Github::PullRequest::SyncChanged.expects(:call).with(Time.current)

      FetchAndSyncAllPullRequestsReputationJob.perform_now
    end
  end
end
