import React, { type ReactNode } from 'react'
import type { ForumThreadSummary, ThreadStates } from '@/components/forum/types'
import { ThreadRow } from './ThreadRow'
import styles from './ThreadList.module.css'

interface ThreadListProps {
  threads: ForumThreadSummary[]
  states: ThreadStates
  // Shown when there are no threads.
  empty: ReactNode
}

export function ThreadList({ threads, states, empty }: ThreadListProps) {
  if (threads.length === 0) {
    return <>{empty}</>
  }

  return (
    <div className={styles.table}>
      {/* Each row says what its numbers are to a screen reader. */}
      <div className={styles.head} aria-hidden="true">
        <span>Thread</span>
        <span className={styles.people}>People</span>
        <span className={styles.numeric}>Replies</span>
        <span className={styles.numeric}>Views</span>
        <span className={styles.numeric}>Activity</span>
      </div>
      <ul aria-label="Threads">
        {threads.map((thread) => (
          <ThreadRow
            key={thread.id}
            thread={thread}
            state={states[thread.id]}
          />
        ))}
      </ul>
    </div>
  )
}
