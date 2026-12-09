import React from 'react'
import type { DraftStatus } from '@/hooks/forum/use-draft'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CheckIcon } from '../icons'
import styles from './DraftIndicator.module.css'

// Says whether the composer's draft is saved. A new status animates in.
export function DraftIndicator({
  status,
  className = '',
}: {
  status: DraftStatus
  className?: string
}) {
  const { t } = useAppTranslation(
    'components/forum/composer/DraftIndicator.tsx'
  )
  if (status === 'idle') {
    return null
  }
  const label =
    status === 'saving'
      ? t('saving')
      : status === 'saved'
      ? t('saved')
      : t('error')
  return (
    <span
      className={`${styles.status} ${status === 'error' ? styles.error : ''} ${
        status === 'saved' ? styles.saved : ''
      } ${className}`}
      aria-live="polite"
    >
      {status === 'saved' && <CheckIcon className={styles.tick} />}
      <span key={status} className={styles.text}>
        {label}
      </span>
    </span>
  )
}
