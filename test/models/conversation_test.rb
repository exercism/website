require "test_helper"

class ConversationTest < ActiveSupport::TestCase
  test "participants_key_for sorts the ids and drops repeats" do
    alice = create :user
    bob = create :user

    expected = Digest::SHA256.hexdigest([alice.id, bob.id].sort.join(","))
    assert_equal expected, Conversation.participants_key_for([bob, alice, bob])
    assert_equal expected, Conversation.participants_key_for([alice.id, bob.id])
  end

  test "a large group's key fits in the index" do
    ids = Array.new(1000) { |i| 1_000_000_000 + i }

    assert_nothing_raised do
      Conversation.create!(participants_key: Conversation.participants_key_for(ids))
    end
  end

  test "there is one conversation for each set of people" do
    alice = create :user
    bob = create :user
    create :conversation, users: [alice, bob]

    assert_raises ActiveRecord::RecordNotUnique do
      Conversation.create!(participants_key: Conversation.participants_key_for([bob, alice]))
    end
  end

  test "participant?" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    assert conversation.participant?(alice)
    refute conversation.participant?(create(:user))
    refute conversation.participant?(nil)
  end

  test "super-trusted people are maintainers, supermentors and moderators" do
    assert Conversation.super_trusted?(create(:user, :maintainer))
    assert Conversation.super_trusted?(create(:user, :maintainer_admin))
    assert Conversation.super_trusted?(create(:user, :admin))
    assert Conversation.super_trusted?(create(:user, :supermentor))
    assert Conversation.super_trusted?(create(:user, roles: [:moderator]))

    refute Conversation.super_trusted?(create(:user))
    refute Conversation.super_trusted?(create(:user, :staff))
    refute Conversation.super_trusted?(create(:user, :founder))
  end

  test "super-trusted people can start a conversation with other super-trusted people only" do
    maintainer = create :user, :maintainer
    supermentor = create :user, :supermentor
    moderator = create :user, roles: [:moderator]
    student = create :user

    assert Conversation.may_start?(maintainer, [supermentor, moderator])
    refute Conversation.may_start?(maintainer, [supermentor, student])
    refute Conversation.may_start?(student, [maintainer])
  end

  test "admins can start a conversation with anyone" do
    admin = create :user, :admin

    assert Conversation.may_start?(admin, [create(:user), create(:user)])
  end

  test "nobody can start a conversation with the system user or the ghost user" do
    admin = create :user, :admin

    refute Conversation.may_start?(admin, [create(:user, :system)])
    refute Conversation.may_start?(admin, [create(:user), create(:user, :ghost)])
  end

  test "may_start_any?" do
    assert Conversation.may_start_any?(create(:user, :admin))
    assert Conversation.may_start_any?(create(:user, :supermentor))
    refute Conversation.may_start_any?(create(:user))
  end

  test "deleting a conversation deletes its participants and messages" do
    conversation = create :conversation
    create(:conversation_message, conversation:)

    conversation.destroy!

    assert_equal 0, Conversation::Participant.count
    assert_equal 0, Conversation::Message.count
  end
end
