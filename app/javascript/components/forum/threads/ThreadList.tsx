import React, { type ReactNode } from 'react'
import type { ForumThreadSummary, ThreadStates } from '@/components/forum/types'
import { ThreadRow } from './ThreadRow'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ThreadList.module.css'

interface ThreadListProps {
  threads: ForumThreadSummary[]
  states: ThreadStates
  // Shown when there are no threads.
  empty: ReactNode
  // Rows that light up once, such as the threads that Show just brought in.
  highlightedIds?: number[]
}

export function ThreadList({
  threads,
  states,
  empty,
  highlightedIds = [],
}: ThreadListProps) {
  const { t } = useAppTranslation('components/forum/threads/ThreadList.tsx')

  if (threads.length === 0) {
    return <>{empty}</>
  }

  return (
    <div className={styles.table}>
      {/* Each row says what its numbers are to a screen reader. */}
      <div className={styles.head} aria-hidden="true">
        <span>{t('thread')}</span>
        <span className={styles.people}>{t('people')}</span>
        <span className={styles.numeric}>{t('replies')}</span>
        <span className={styles.numeric}>{t('views')}</span>
        <span className={styles.numeric}>{t('activity')}</span>
      </div>
      <ul aria-label={t('threads')}>
        {threads.map((thread) => (
          <ThreadRow
            key={thread.id}
            thread={thread}
            state={states[thread.id]}
            isHighlighted={highlightedIds.includes(thread.id)}
          />
        ))}
      </ul>
    </div>
  )
}
