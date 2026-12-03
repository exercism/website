import React from 'react'
import type { ForumThread } from '@/components/forum/types'
import styles from './ThreadHeader.module.css'

// The thread's title. Where it belongs, its numbers and its status are in the
// glance box beside it.
export function ThreadHeader({ thread }: { thread: ForumThread }) {
  return (
    <header className={styles.header}>
      <h1 className={styles.title}>{thread.title}</h1>
      {thread.isClosed && (
        <p className={styles.closed}>
          This thread is closed. New replies are not allowed.
        </p>
      )}
    </header>
  )
}
