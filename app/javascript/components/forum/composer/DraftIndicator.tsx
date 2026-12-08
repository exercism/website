import React from 'react'
import type { DraftStatus } from '@/hooks/forum/use-draft'
import { CheckIcon } from '../icons'
import styles from './DraftIndicator.module.css'

const LABELS: Record<DraftStatus, string> = {
  idle: '',
  saving: 'Saving draft…',
  saved: 'Draft saved',
  error: 'Draft not saved',
}

// Says whether the composer's draft is saved. A new status animates in.
export function DraftIndicator({
  status,
  className = '',
}: {
  status: DraftStatus
  className?: string
}) {
  if (LABELS[status] === '') {
    return null
  }
  return (
    <span
      className={`${styles.status} ${status === 'error' ? styles.error : ''} ${
        status === 'saved' ? styles.saved : ''
      } ${className}`}
      aria-live="polite"
    >
      {status === 'saved' && <CheckIcon className={styles.tick} />}
      <span key={status} className={styles.text}>
        {LABELS[status]}
      </span>
    </span>
  )
}
