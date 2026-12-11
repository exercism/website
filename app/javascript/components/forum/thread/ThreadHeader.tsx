import React from 'react'
import type { ForumThread, ThreadViewerState } from '@/components/forum/types'
import { ThreadTitle } from '../common/ThreadTitle'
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
  return (
    <header className={styles.header}>
      <div className={styles.titleRow}>
        <h1 className={styles.title}>
          <ThreadTitle html={thread.titleHtml} />
        </h1>
        <ThreadWatchToggle
          threadId={thread.id}
          isWatching={viewerState?.isWatching ?? false}
        />
      </div>
    </header>
  )
}
