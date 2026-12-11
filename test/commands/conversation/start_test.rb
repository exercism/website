require "test_helper"

class Conversation::StartTest < ActiveSupport::TestCase
  test "starts a conversation with the first message" do
    admin = create :user, :admin
    alice = create :user
    bob = create :user

    conversation = Conversation::Start.(admin, [alice, bob], "Hi both")

    assert_equal [admin, alice, bob].map(&:id).sort, conversation.users.pluck(:id).sort
    assert_equal ["Hi both"], conversation.messages.pluck(:content_markdown)
    assert_equal admin, conversation.messages.first.user
  end

  test "uses the conversation these people already have" do
    admin = create :user, :admin
    alice = create :user
    existing = Conversation::Start.(admin, [alice], "First")

    conversation = Conversation::Start.(admin, [alice], "Second")

    assert_equal existing, conversation
    assert_equal %w[First Second], conversation.messages.order(:id).pluck(:content_markdown)
    assert_equal 1, Conversation.count
  end

  test "a different set of people gets a different conversation" do
    admin = create :user, :admin
    alice = create :user
    bob = create :user

    one = Conversation::Start.(admin, [alice], "Hi Alice")
    group = Conversation::Start.(admin, [alice, bob], "Hi both")

    refute_equal one, group
  end

  test "leaves out the starter if they are among the recipients" do
    admin = create :user, :admin
    alice = create :user

    conversation = Conversation::Start.(admin, [admin, alice], "Hi")

    assert_equal 2, conversation.participants.count
  end

  test "needs someone else to talk to" do
    admin = create :user, :admin

    assert_raises(ConversationNotAllowedError) { Conversation::Start.(admin, [admin], "Hi") }
    assert_equal 0, Conversation.count
  end

  test "refuses people who can't start a conversation with the recipients" do
    maintainer = create :user, :maintainer
    student = create :user

    assert_raises(ConversationNotAllowedError) { Conversation::Start.(maintainer, [student], "Hi") }
    assert_raises(ConversationNotAllowedError) { Conversation::Start.(student, [maintainer], "Hi") }
    assert_equal 0, Conversation.count
  end

  test "nobody can message the system user or the ghost user" do
    admin = create :user, :admin
    system = create :user, :system
    ghost = create :user, :ghost

    assert_raises(ConversationNotAllowedError) { Conversation::Start.(admin, [system], "Hi") }
    assert_raises(ConversationNotAllowedError) { Conversation::Start.(admin, [create(:user), ghost], "Hi") }
    assert_equal 0, Conversation.count
  end

  test "an empty message creates nothing" do
    admin = create :user, :admin

    assert_raises(ActiveRecord::RecordInvalid) { Conversation::Start.(admin, [create(:user)], "") }
    assert_equal 0, Conversation.count
    assert_equal 0, Conversation::Participant.count
  end

  test "emails the recipients once the conversation exists" do
    admin = create :user, :admin
    alice = create :user

    assert_enqueued_with(job: MandateJob) do
      Conversation::Start.(admin, [alice], "Hi")
    end
  end
end
