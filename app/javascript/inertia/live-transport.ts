import { actionCable } from '@inertiajs/core/actionCable'
import type {
  ActionCableConsumer,
  ActionCableSubscription,
} from '@inertiajs/core/actionCable'

// The consumer uses window when its module loads, so it is only imported in the
// browser, the first time a page has live props to listen for. The other pages
// don't load it.
const consumer: ActionCableConsumer = {
  subscriptions: {
    create: (identifier, mixin) => {
      let subscription: ActionCableSubscription | null = null
      let isWanted = true

      import('@/utils/action-cable-consumer').then(({ default: shared }) => {
        if (isWanted) {
          subscription = shared.subscriptions.create(identifier, mixin)
        }
      })

      return {
        unsubscribe: () => {
          isWanted = false
          subscription?.unsubscribe()
        },
      }
    },
  },
}

// Live props hear of changes over the socket that the rest of the page uses.
// See Inertia::Page#live in app/inertia/page.rb and InertiaChannel.
export const liveTransport = actionCable({ consumer })
