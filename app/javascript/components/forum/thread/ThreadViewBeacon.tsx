import { useEffect } from 'react'
import { threadViewsUrl } from '@/utils/forum/api'

// Threads counted since the document loaded, so paging through a thread or
// coming back to it counts once.
const countedThreadIds = new Set<number>()

/**
 * Tells the server that someone viewed the thread. The page HTML is cached
 * for anonymous visitors, so the server can't count views itself. It counts
 * only signed-out visitors here, because a signed-in visitor's view is counted
 * when their reading is saved.
 */
export function ThreadViewBeacon({ threadId }: { threadId: number }) {
  useEffect(() => {
    if (countedThreadIds.has(threadId)) {
      return
    }
    countedThreadIds.add(threadId)
    navigator.sendBeacon(threadViewsUrl(threadId))
  }, [threadId])

  return null
}
