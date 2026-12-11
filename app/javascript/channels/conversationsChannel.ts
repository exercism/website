import { camelizeKeys } from 'humps'
import consumer from '../utils/action-cable-consumer'
import type { ConversationMessage } from '@/components/conversations/types'

// What ConversationsChannel.broadcast_changed! sends. A new or edited message
// comes as the viewer would see it. Any other change carries only the
// conversation's id.
export type ConversationChange = { conversationId: number } & (
  | {
      change: 'message_created' | 'message_updated'
      message: ConversationMessage
    }
  | { change: 'message_deleted'; messageId: number }
  | { change?: undefined }
)

// Signed-out visitors can't subscribe. onReconnect runs when the connection
// comes back after dropping, as anything sent meanwhile was lost.
export class ConversationsChannel {
  subscription: ActionCable.Channel

  constructor(
    onChange: (change: ConversationChange) => void,
    onReconnect: () => void
  ) {
    let hasDisconnected = false
    this.subscription = consumer.subscriptions.create(
      { channel: 'ConversationsChannel' },
      {
        received: (data: unknown) =>
          onChange(camelizeKeys(data) as ConversationChange),
        connected: () => {
          if (hasDisconnected) onReconnect()
          hasDisconnected = false
        },
        disconnected: () => {
          hasDisconnected = true
        },
      }
    )
  }

  disconnect(): void {
    this.subscription.unsubscribe()
  }
}
