require "test_helper"

class Submission::TestRunsChannelTest < ActionCable::Channel::TestCase
  test ".broadcast! broadcasts test run" do
    submission = create :submission
    test_run = create :submission_test_run,
      submission:,
      ops_status: 403,
      raw_results: { message: nil }

    assert_broadcast_on(
      submission.id,
      test_run: SerializeSubmissionTestRun.(test_run)
    ) do
      Submission::TestRunsChannel.broadcast!(test_run)
    end
  end

  test "subscribes the submission's owner" do
    submission = create :submission
    stub_connection(current_user: submission.solution.user)

    subscribe submission_uuid: submission.uuid

    assert subscription.confirmed?
    assert_has_stream_for submission.id
  end

  test "rejects a submission owned by another user" do
    submission = create :submission
    stub_connection(current_user: create(:user))

    subscribe submission_uuid: submission.uuid

    assert subscription.rejected?
    assert_no_streams
  end

  test "rejects an unknown submission" do
    stub_connection(current_user: create(:user))

    subscribe submission_uuid: "unknown"

    assert subscription.rejected?
    assert_no_streams
  end
end
