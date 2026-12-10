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

  test "pages through the conversations" do
    alice = create :user
    time = 1.hour.ago
    first = create :conversation, users: [alice, create(:user)], last_message_at: time
    # The same time as the one before, so the id decides.
    second = create :conversation, users: [alice, create(:user)], last_message_at: time
    third = create :conversation, users: [alice, create(:user)], last_message_at: 2.hours.ago
    empty = create :conversation, users: [alice, create(:user)], last_message_at: nil
    newer_empty = create :conversation, users: [alice, create(:user)], last_message_at: nil

    page = Conversation::RetrieveForUser.(alice, limit: 2).to_a
    assert_equal [second, first], page

    page = Conversation::RetrieveForUser.(alice, after: page.last, limit: 2).to_a
    assert_equal [third, newer_empty], page

    page = Conversation::RetrieveForUser.(alice, after: page.last, limit: 2).to_a
    assert_equal [empty], page
  end
end
