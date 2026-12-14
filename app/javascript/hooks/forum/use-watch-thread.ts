import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { unwatchThread, watchThread } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// Watches the thread, or mutes it, and updates the page's viewerState and the
// thread's watchers count. onSaved gets whether they now watch it.
export function useWatchThread(
  threadId: number,
  isWatching: boolean,
  onSaved: (isWatching: boolean) => void
) {
  const { t } = useAppTranslation('hooks/forum/use-watch-thread.ts')
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()

  const toggle = () =>
    run(async () => {
      const result = isWatching
        ? await unwatchThread(threadId)
        : await watchThread(threadId)
      threadPage.watchChanged(threadId, result)
      onSaved(result.isWatching)
    }, t('saveFailed'))

  return { busy, toggle }
}
