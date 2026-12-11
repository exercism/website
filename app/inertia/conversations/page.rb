# The base class for the private messages pages (pages/Conversations). Only
# the people in a conversation can see it, so every page is private. Both pages
# list the user's conversations down the side, with New conversation above.
class Inertia::Conversations::Page < Inertia::Page
  access :private

  def initialize(user)
    super()

    @user = user
  end

  def props
    {
      copy: translations("conversations.copy"),
      conversations: computed { SerializeConversations.(Conversation::RetrieveForUser.(user), user) },
      can_start: Conversation.may_start_any?(user),
      is_admin: user.admin?,
      links: {
        conversations: helpers.api_conversations_path,
        create: helpers.api_conversations_path,
        recipients: helpers.recipients_api_conversations_path,
        preview: helpers.markdown_preview_api_conversations_path
      }
    }
  end

  private
  attr_reader :user
end
