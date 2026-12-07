import { useState } from 'react'
import toast from 'react-hot-toast'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { unwatchThread, watchThread } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

// Watches the thread, or mutes it, and updates the page's viewerState.
export function useWatchThread(threadId: number, isWatching: boolean) {
  const threadPage = useThreadPageUpdates()
  const [busy, setBusy] = useState(false)

  const toggle = async () => {
    if (busy) {
      return
    }
    setBusy(true)
    try {
      const watching = isWatching
        ? await unwatchThread(threadId)
        : await watchThread(threadId)
      threadPage.watchChanged(threadId, watching)
    } catch (error) {
      reportError(error)
      toast.error("We couldn't change that. Please try again.")
    } finally {
      setBusy(false)
    }
  }

  return { busy, toggle }
}
