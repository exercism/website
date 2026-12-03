import consumer from '../utils/action-cable-consumer'

// The server sends a message with no data whenever something on the
// moderation pages changes. It only lets moderators and admins subscribe.
export class ModeratorsChannel {
  subscription: ActionCable.Channel

  constructor(onChange: () => void) {
    this.subscription = consumer.subscriptions.create(
      { channel: 'ModeratorsChannel' },
      { received: onChange }
    )
  }

  disconnect(): void {
    this.subscription.unsubscribe()
  }
}
