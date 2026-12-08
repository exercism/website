import React from 'react'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { useAnswerToggle } from '@/hooks/forum/use-answer-toggle'
import { CheckIcon, CloseIcon } from '../icons'
import styles from './AnswerTag.module.css'

// The "Marked as the answer" tag on the post that solved the thread. For someone
// who can unmark it, the tag turns into "Unmark as answer" when they point at it.
export function AnswerTag({
  post,
  thread,
  canUnmark,
  justMarked,
}: {
  post: ForumPost
  thread: ForumThread
  canUnmark: boolean
  // For a moment the tag is white with a border.
  justMarked: boolean
}) {
  const { busy, toggle } = useAnswerToggle(post, thread)
  const label = (
    <span className={styles.label}>
      <CheckIcon />
      Marked as the answer
    </span>
  )

  if (!canUnmark) {
    return (
      <span className={`${styles.tag} ${justMarked ? styles.justMarked : ''}`}>
        {label}
      </span>
    )
  }
  return (
    <button
      type="button"
      className={`${styles.tag} ${
        justMarked ? styles.justMarked : styles.canUnmark
      }`}
      aria-label="Marked as the answer. Unmark as the answer"
      disabled={busy}
      onClick={toggle}
    >
      {label}
      <span className={styles.unmark}>
        <CloseIcon />
        Unmark as answer
      </span>
    </button>
  )
}

// What replaces the tag for a moment after the post is unmarked.
export function UnmarkedTag() {
  return (
    <span className={`${styles.tag} ${styles.unmarked}`}>
      No longer the answer
    </span>
  )
}
