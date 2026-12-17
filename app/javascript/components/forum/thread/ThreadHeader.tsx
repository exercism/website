import React from 'react'
import type { ForumThread, ThreadViewerState } from '@/components/forum/types'
import { ThreadTitle } from '../common/ThreadTitle'
import { EditTitleButton } from './EditTitleButton'
import { ThreadWatchToggle } from './ThreadWatchToggle'
import styles from './ThreadHeader.module.css'

// The thread's title, the Watch button, and for its author and moderators a
// pencil to change the title. Where the thread belongs and its numbers are in
// the glance box beside it.
export function ThreadHeader({
  thread,
  viewerState,
}: {
  thread: ForumThread
  viewerState: ThreadViewerState | null
}) {
  const canEditTitle = viewerState?.canEditTitle ?? false

  return (
    <header className={styles.header}>
      <div className={styles.titleRow}>
        <h1
          className={`${styles.title} ${canEditTitle ? styles.editable : ''}`}
        >
          <ThreadTitle html={thread.titleHtml} />
        </h1>
        <span
          className={`${styles.buttons} ${canEditTitle ? styles.editable : ''}`}
        >
          <ThreadWatchToggle
            threadId={thread.id}
            isWatching={viewerState?.isWatching ?? false}
          />
          {canEditTitle && <EditTitleButton thread={thread} />}
        </span>
      </div>
    </header>
  )
}
