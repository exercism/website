require "test_helper"

class Conversation::RetrieveForUserTest < ActiveSupport::TestCase
  test "lists the user's conversations, newest message first" do
    alice = create :user
    old = create :conversation, users: [alice, create(:user)], last_message_at: 2.days.ago
    recent = create :conversation, users: [alice, create(:user)], last_message_at: 1.hour.ago
    empty = create :conversation, users: [alice, create(:user)], last_message_at: nil
    create :conversation

    assert_equal [recent, old, empty], Conversation::RetrieveForUser.(alice).to_a
  end
end
