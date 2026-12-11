import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './StatusTag.module.css'

// Says whether a thread is resolved.
export function StatusTag({ isResolved }: { isResolved: boolean }) {
  const { t } = useAppTranslation('components/forum/common/StatusTag.tsx')

  return (
    <span
      className={`${styles.tag} ${
        isResolved ? styles.resolved : styles.unresolved
      }`}
    >
      {isResolved ? t('resolved') : t('unresolved')}
    </span>
  )
}
