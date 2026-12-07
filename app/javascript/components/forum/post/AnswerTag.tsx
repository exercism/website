import React from 'react'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { useAnswerToggle } from '@/hooks/forum/use-answer-toggle'
import { CheckIcon, CloseIcon } from '../icons'
import styles from './AnswerTag.module.css'

// The "Answer" tag on the post that solved the thread. For someone who can
// unmark it, the tag turns into "Unmark" when they point at it.
export function AnswerTag({
  post,
  thread,
  canUnmark,
}: {
  post: ForumPost
  thread: ForumThread
  canUnmark: boolean
}) {
  const { busy, toggle } = useAnswerToggle(post, thread)
  const label = (
    <span className={styles.label}>
      <CheckIcon />
      Answer
    </span>
  )

  if (!canUnmark) {
    return <span className={styles.tag}>{label}</span>
  }
  return (
    <button
      type="button"
      className={`${styles.tag} ${styles.canUnmark}`}
      aria-label="Answer. Unmark as the answer"
      title="Unmark as the answer"
      disabled={busy}
      onClick={toggle}
    >
      {label}
      <span className={styles.unmark}>
        <CloseIcon />
        Unmark
      </span>
    </button>
  )
}
