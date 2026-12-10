import { useEffect, useRef } from 'react'
import { router } from '@inertiajs/react'

// Each reload is a request to the page's controller, and counts toward the
// user's limit of 60 requests a minute. So reloads are at least this far apart.
const MIN_GAP = 1000

/**
 * Keeps a messages page up to date as people write. When one of the viewer's
 * conversations changes, the page loads the list again, and the messages too
 * if it is the open conversation. Changes close together make one reload.
 */
export function useConversationUpdates(openId?: number): void {
  // In a ref, so that moving to another conversation keeps the subscription.
  const open = useRef(openId)
  open.current = openId

  useEffect(() => {
    let channel: { disconnect: () => void } | null = null
    let isMounted = true
    let timer: ReturnType<typeof setTimeout> | null = null
    let lastReloadAt = 0
    const props = new Set<string>()

    const reload = () => {
      timer = null
      lastReloadAt = Date.now()
      router.reload({ only: [...props] })
      props.clear()
    }

    const changed = (conversationId: number) => {
      props.add('conversations')
      if (conversationId === open.current) props.add('messages')
      timer ??= setTimeout(
        reload,
        Math.max(0, lastReloadAt + MIN_GAP - Date.now())
      )
    }

    // The consumer uses window when its module loads, so it is only imported
    // in the browser.
    import('@/channels/conversationsChannel').then(
      ({ ConversationsChannel }) => {
        if (!isMounted) return

        channel = new ConversationsChannel(changed)
      }
    )

    return () => {
      isMounted = false
      channel?.disconnect()
      if (timer) clearTimeout(timer)
    }
  }, [])
}
