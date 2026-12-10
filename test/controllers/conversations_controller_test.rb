require "test_helper"

class ConversationsControllerTest < ActionDispatch::IntegrationTest
  test "index needs a signed-in user" do
    get conversations_path

    assert_response :redirect
  end

  test "index lists the user's conversations" do
    alice = create :user, handle: "alice"
    sign_in!(alice)
    bob = create :user, handle: "bob"
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: bob, content_markdown: "Hello **Alice**"
    conversation.update!(last_message_at: message.created_at)
    create :conversation

    get conversations_path

    assert_response :success
    assert_inertia_component "Conversations/Index"
    assert_inertia_props(
      conversations: [
        {
          id: conversation.id,
          people: [{ handle: "bob", name: bob.name, avatarUrl: bob.avatar_url, flair: nil, profileUrl: nil }],
          latestMessage: { authorHandle: "bob", excerpt: "Hello Alice" },
          lastMessageAt: message.created_at.iso8601,
          messageCount: 1,
          unreadCount: 1,
          isMuted: false,
          links: { self: conversation_path(conversation) }
        }
      ],
      hasMoreConversations: false,
      canStart: false,
      isAdmin: false,
      links: {
        conversations: api_conversations_path,
        create: api_conversations_path,
        existing: existing_api_conversations_path,
        recipients: recipients_api_conversations_path
      }
    )
    assert_equal "Your Private Messages", inertia.props[:copy][:title]
  end

  test "index sends the first page of conversations" do
    alice = create :user
    sign_in!(alice)
    31.times { create :conversation, users: [alice, create(:user)] }

    get conversations_path

    assert_equal 30, inertia.props[:conversations].size
    assert inertia.props[:hasMoreConversations]
  end

  test "index lets super-trusted people start conversations" do
    sign_in!(create(:user, :supermentor))

    get conversations_path

    assert inertia.props[:canStart]
  end

  test "show renders the conversation and leaves the reading to the page" do
    alice = create :user, handle: "alice"
    sign_in!(alice)
    bob = create :user, handle: "bob"
    conversation = create :conversation, users: [alice, bob]
    first = create :conversation_message, conversation:, user: bob
    participant = conversation.participants.find_by(user: alice)
    participant.update!(last_read_message_id: first.id)
    second = create :conversation_message, conversation:, user: bob

    get conversation_path(conversation)

    assert_response :success
    assert_inertia_component "Conversations/Show"
    assert_equal [first.id, second.id], inertia.props[:messages].pluck(:id)
    assert_equal first.id, inertia.props[:lastReadMessageId]
    assert_equal ["bob"], inertia.props[:conversation][:people].pluck(:handle)
    # Opening the conversation doesn't mark the new message as read.
    assert_equal [1], inertia.props[:conversations].pluck(:unreadCount)
    assert_equal api_conversation_messages_path(conversation), inertia.props[:conversation][:links][:messages]
    assert_equal api_conversation_reading_path(conversation), inertia.props[:conversation][:links][:reading]
    assert_equal first.id, participant.reload.last_read_message_id
    assert_equal "Messages with @bob | Exercism", inertia.props[:meta][:title]
    assert_equal 2, inertia.props[:conversation][:messageCount]
    assert_equal "bob", inertia.props[:conversation][:starter][:author][:handle]
    assert_equal first.created_at.iso8601, inertia.props[:conversation][:starter][:createdAt]
    refute inertia.props[:hasEarlierMessages]
  end

  test "show sends the latest messages, and says there are earlier ones" do
    alice = create :user
    sign_in!(alice)
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    messages = create_list(:conversation_message, 55, conversation:, user: alice)

    get conversation_path(conversation)

    assert_equal messages.last(50).map(&:id), inertia.props[:messages].pluck(:id)
    assert inertia.props[:hasEarlierMessages]
    assert_equal 55, inertia.props[:conversation][:messageCount]
  end

  test "show is missing for people outside the conversation" do
    sign_in!
    conversation = create :conversation

    get conversation_path(conversation)

    assert_response :not_found
  end
end
