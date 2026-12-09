FactoryBot.define do
  factory :conversation_message_notification, class: "User::Notifications::ConversationMessageNotification" do
    user
    params do
      message = create(:conversation_message)
      { message_id: message.id, conversation_id: message.conversation_id, sender_handle: message.user.handle }
    end
  end
end
