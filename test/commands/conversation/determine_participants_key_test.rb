require "test_helper"

class Conversation::DetermineParticipantsKeyTest < ActiveSupport::TestCase
  test "sorts the ids and drops repeats" do
    alice = create :user
    bob = create :user

    expected = Digest::SHA256.hexdigest([alice.id, bob.id].sort.join(","))
    assert_equal expected, Conversation::DetermineParticipantsKey.([bob, alice, bob])
    assert_equal expected, Conversation::DetermineParticipantsKey.([alice.id, bob.id])
  end

  test "a large group's key fits in the index" do
    ids = Array.new(1000) { |i| 1_000_000_000 + i }

    assert_nothing_raised do
      Conversation.create!(participants_key: Conversation::DetermineParticipantsKey.(ids))
    end
  end
end
