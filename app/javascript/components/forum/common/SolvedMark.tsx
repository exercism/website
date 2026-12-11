import React from 'react'
import { SquareTickIcon } from '../icons'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './SolvedMark.module.css'

// The green ticked box of a resolved thread. It is 18px, or --solved-size.
export function SolvedMark({ className = '' }: { className?: string }) {
  const { t } = useAppTranslation('components/forum/common/SolvedMark.tsx')

  return (
    <span
      role="img"
      aria-label={t('resolved')}
      title={t('resolved')}
      className={`${styles.mark} ${className}`}
    >
      <SquareTickIcon className={styles.icon} />
    </span>
  )
}
