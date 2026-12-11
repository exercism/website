require "test_helper"

class DiscussionPostListChannelTest < ActionCable::Channel::TestCase
  test "subscribes the discussion's mentor" do
    discussion = create :mentor_discussion
    stub_connection(current_user: discussion.mentor)

    subscribe discussion_uuid: discussion.uuid

    assert subscription.confirmed?
    assert_has_stream_for discussion
  end

  test "rejects an unknown discussion" do
    stub_connection(current_user: create(:user))

    subscribe discussion_uuid: "unknown"

    assert subscription.rejected?
    assert_no_streams
  end

  test "rejects a user who can't view the discussion" do
    discussion = create :mentor_discussion
    stub_connection(current_user: create(:user))

    subscribe discussion_uuid: discussion.uuid

    assert subscription.rejected?
    assert_no_streams
  end
end
