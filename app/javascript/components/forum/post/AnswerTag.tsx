import React from 'react'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { useAnswerToggle } from '@/hooks/forum/use-answer-toggle'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CheckIcon, CloseIcon } from '../icons'
import styles from './AnswerTag.module.css'

// The "Marked as the resolution" tag on the post that resolved the thread. For someone
// who can unmark it, the tag turns into "Unmark as resolution" when they point at it.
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
  const { t } = useAppTranslation('components/forum/post/AnswerTag.tsx')
  const { busy, toggle } = useAnswerToggle(post, thread)
  const label = (
    <span className={styles.label}>
      <CheckIcon />
      {t('markedAsTheResolution')}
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
      aria-label={t('unmarkLabel')}
      disabled={busy}
      onClick={toggle}
    >
      {label}
      <span className={styles.unmark}>
        <CloseIcon />
        {t('unmarkAsResolution')}
      </span>
    </button>
  )
}

// What replaces the tag for a moment after the post is unmarked.
export function UnmarkedTag() {
  const { t } = useAppTranslation('components/forum/post/AnswerTag.tsx')
  return (
    <span className={`${styles.tag} ${styles.unmarked}`}>
      {t('noLongerTheResolution')}
    </span>
  )
}
