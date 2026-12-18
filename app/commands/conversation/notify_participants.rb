class Conversation::NotifyParticipants
  include Mandate

  initialize_with :conversation, change: nil, message: nil

  def call
    ActiveRecord.after_all_transactions_commit do
      ConversationsChannel.broadcast_changed!(conversation, change:, message:)
    end
  end
end
