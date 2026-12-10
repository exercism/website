import consumer from '../utils/action-cable-consumer'

type ConversationsMessage = {
  type: 'conversations.changed'
  conversation_id: number
}

// The server tells each person when one of their conversations changes, with
// only the conversation's id. Signed-out visitors can't subscribe.
export class ConversationsChannel {
  subscription: ActionCable.Channel

  constructor(onChange: (conversationId: number) => void) {
    this.subscription = consumer.subscriptions.create(
      { channel: 'ConversationsChannel' },
      {
        received: (message: ConversationsMessage) =>
          onChange(message.conversation_id),
      }
    )
  }

  disconnect(): void {
    this.subscription.unsubscribe()
  }
}
