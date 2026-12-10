# Tells everyone in the conversation who has a messages page open that it
# changed, so the page loads it again. The message goes out once the change is
# committed, so a page never loads the conversation from before it.
class Conversation::NotifyParticipants
  include Mandate

  initialize_with :conversation

  def call
    ActiveRecord.after_all_transactions_commit { ConversationsChannel.broadcast_changed!(conversation) }
  end
end
