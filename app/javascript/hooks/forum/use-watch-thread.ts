import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { unwatchThread, watchThread } from '@/utils/forum/api'

// Watches the thread, or mutes it, and updates the page's viewerState.
export function useWatchThread(threadId: number, isWatching: boolean) {
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()

  const toggle = () =>
    run(async () => {
      const watching = isWatching
        ? await unwatchThread(threadId)
        : await watchThread(threadId)
      threadPage.watchChanged(threadId, watching)
    }, "We couldn't change that. Please try again.")

  return { busy, toggle }
}
