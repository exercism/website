import React from 'react'
import type { ForumThread, ThreadViewerState } from '@/components/forum/types'
import { SolvedMark } from '../common/SolvedMark'
import { WatchToggle } from './WatchToggle'
import styles from './ThreadHeader.module.css'

// The thread's title, with a tick if it is solved, and the Watch button. Where
// the thread belongs and its numbers are in the glance box beside it.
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
          {thread.resolutionPost && <SolvedMark className={styles.solved} />}
          {thread.title}
        </h1>
        <WatchToggle
          threadId={thread.id}
          isWatching={viewerState?.isWatching ?? false}
        />
      </div>
      {thread.isClosed && (
        <p className={styles.closed}>
          This thread is closed. New replies are not allowed.
        </p>
      )}
    </header>
  )
}
