import { useEffect, useRef } from 'react'
import type { ConversationChange } from '@/channels/conversationsChannel'

// Each list update is a request to the API, and counts toward the user's
// limit of 60 requests a minute, along with the page's reading saves (up to
// 30 a minute). So list updates are at least this far apart.
const MIN_GAP = 2000

export type ConversationUpdates = {
  // The open conversation, if there is one.
  openId?: number
  // A change to the open conversation, as soon as it arrives.
  onOpenChanged?: (change: ConversationChange) => void
  // The conversations that changed, so the list can load them again.
  onListChanged: (ids: number[]) => void
  // The connection came back after dropping, and anything sent meanwhile was
  // lost.
  onReconnect: () => void
}

/**
 * Keeps a messages page up to date as people write. The open conversation
 * gets each change as it comes, with the message in it. The list hears which
 * conversations changed, and changes close together come in one go.
 */
export function useConversationUpdates(updates: ConversationUpdates): void {
  // In a ref, so that moving to another conversation keeps the subscription.
  const latest = useRef(updates)
  latest.current = updates

  useEffect(() => {
    let channel: { disconnect: () => void } | null = null
    let isMounted = true
    let timer: ReturnType<typeof setTimeout> | null = null
    let lastFlushAt = 0
    const changedIds = new Set<number>()

    const flush = () => {
      timer = null
      lastFlushAt = Date.now()
      latest.current.onListChanged([...changedIds])
      changedIds.clear()
    }

    const changed = (change: ConversationChange) => {
      if (change.conversationId === latest.current.openId)
        latest.current.onOpenChanged?.(change)

      changedIds.add(change.conversationId)
      timer ??= setTimeout(
        flush,
        Math.max(0, lastFlushAt + MIN_GAP - Date.now())
      )
    }

    const reconnected = () => latest.current.onReconnect()

    // The consumer uses window when its module loads, so it is only imported
    // in the browser.
    import('@/channels/conversationsChannel').then(
      ({ ConversationsChannel }) => {
        if (!isMounted) return

        channel = new ConversationsChannel(changed, reconnected)
      }
    )

    return () => {
      isMounted = false
      channel?.disconnect()
      if (timer) clearTimeout(timer)
    }
  }, [])
}
