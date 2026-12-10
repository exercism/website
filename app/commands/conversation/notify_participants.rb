# Tells everyone in the conversation who has a messages page open that it
# changed. The message goes out once the change is committed, so a page never
# sees the conversation from before it.
#
# change is :message_created, :message_updated or :message_deleted, with the
# message, so that an open conversation can update that one message. Without
# one, an open conversation loads its messages again.
class Conversation::NotifyParticipants
  include Mandate

  initialize_with :conversation, change: nil, message: nil

  def call
    ActiveRecord.after_all_transactions_commit do
      ConversationsChannel.broadcast_changed!(conversation, change:, message:)
    end
  end
end
