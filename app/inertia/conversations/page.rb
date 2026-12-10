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
      # The first page. The list loads the rest from the API as the reader
      # scrolls down it.
      conversations: computed { SerializeConversations.(first_conversations.first(per_page), user) },
      has_more_conversations: computed { first_conversations.size > per_page },
      can_start: Conversation.may_start_any?(user),
      is_admin: user.admin?,
      links: {
        conversations: helpers.api_conversations_path,
        create: helpers.api_conversations_path,
        existing: helpers.existing_api_conversations_path,
        recipients: helpers.recipients_api_conversations_path
      }
    }
  end

  private
  attr_reader :user

  def per_page = Conversation::RetrieveForUser::PER_PAGE

  # One more than a page, to tell whether there are more.
  memoize
  def first_conversations = Conversation::RetrieveForUser.(user, limit: per_page + 1).to_a
end
