import React, { type ReactNode } from 'react'
import type { ForumThreadSummary, ThreadStates } from '@/components/forum/types'
import { ThreadRow } from './ThreadRow'
import styles from './ThreadList.module.css'

interface ThreadListProps {
  threads: ForumThreadSummary[]
  states: ThreadStates
  // Shown when there are no threads.
  empty: ReactNode
  showCategory?: boolean
}

export function ThreadList({
  threads,
  states,
  empty,
  showCategory = true,
}: ThreadListProps) {
  if (threads.length === 0) {
    return <>{empty}</>
  }

  return (
    <div className={styles.table} role="table" aria-label="Threads">
      <div className={styles.head} role="row">
        <span role="columnheader">Thread</span>
        <span role="columnheader" className={styles.people}>
          People
        </span>
        <span role="columnheader" className={styles.numeric}>
          Replies
        </span>
        <span role="columnheader" className={styles.numeric}>
          Views
        </span>
        <span role="columnheader" className={styles.numeric}>
          Activity
        </span>
      </div>
      {threads.map((thread) => (
        <ThreadRow
          key={thread.id}
          thread={thread}
          state={states[thread.id]}
          showCategory={showCategory}
        />
      ))}
    </div>
  )
}
