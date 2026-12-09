import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './StatusTag.module.css'

// Says whether a thread has an answer.
export function StatusTag({ isSolved }: { isSolved: boolean }) {
  const { t } = useAppTranslation('components/forum/common/StatusTag.tsx')

  return (
    <span
      className={`${styles.tag} ${isSolved ? styles.solved : styles.unsolved}`}
    >
      {isSolved ? t('solved') : t('unsolved')}
    </span>
  )
}
