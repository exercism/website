require "test_helper"

class LatestIterationStatusChannelTest < ActionCable::Channel::TestCase
  test "subscribes the submission's owner" do
    submission = create :submission
    stub_connection(current_user: submission.solution.user)

    subscribe uuid: submission.uuid

    assert subscription.confirmed?
    assert_has_stream "latest_iteration_status:#{submission.uuid}"
  end

  test "rejects an unknown submission" do
    stub_connection(current_user: create(:user))

    subscribe uuid: "unknown"

    assert subscription.rejected?
    assert_no_streams
  end

  test "rejects a signed-out connection" do
    submission = create :submission
    stub_connection(current_user: nil)

    subscribe uuid: submission.uuid

    assert subscription.rejected?
    assert_no_streams
  end
end
