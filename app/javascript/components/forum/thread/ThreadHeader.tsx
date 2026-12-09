import React from 'react'
import type { ForumThread, ThreadViewerState } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ThreadWatchToggle } from './ThreadWatchToggle'
import styles from './ThreadHeader.module.css'

// The thread's title, and the Watch button. Where the thread belongs and its numbers are in the glance box beside it.
export function ThreadHeader({
  thread,
  viewerState,
}: {
  thread: ForumThread
  viewerState: ThreadViewerState | null
}) {
  const { t } = useAppTranslation('components/forum/thread/ThreadHeader.tsx')
  return (
    <header className={styles.header}>
      <div className={styles.titleRow}>
        <h1 className={styles.title}>{thread.title}</h1>
        <ThreadWatchToggle
          threadId={thread.id}
          isWatching={viewerState?.isWatching ?? false}
        />
      </div>
      {thread.isClosed && <p className={styles.closed}>{t('closed')}</p>}
    </header>
  )
}
