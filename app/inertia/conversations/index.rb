# The list of the user's conversations, with the button to start a new one
# (pages/Conversations/Index.tsx)
class Inertia::Conversations::Index < Inertia::Conversations::Page
  component "Conversations/Index"

  def props
    {
      **super,
      conversations: computed { SerializeConversations.(Conversation::RetrieveForUser.(user), user) },
      can_start: Conversation.may_start_any?(user),
      is_admin: user.admin?,
      links: {
        create: helpers.api_conversations_path,
        recipients: helpers.recipients_api_conversations_path
      }
    }
  end
end
