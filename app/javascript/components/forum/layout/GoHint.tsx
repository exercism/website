import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './GoHint.module.css'

// In rows, so a phone can show three keys, then two, then two. A wide screen
// shows them all on one line.
const ROWS = [
  ['h', 'l', 'n'],
  ['u', 't'],
  ['j', 'k'],
] as const

// For the second after g: which key goes where. Screen readers hear it too.
export function GoHint({ isShown }: { isShown: boolean }): JSX.Element | null {
  const { t } = useAppTranslation('components/forum/layout/GoHint.tsx')
  if (!isShown) {
    return null
  }
  return (
    <div className={styles.hint} role="status">
      <span className={styles.label}>{t('goTo')}</span>
      {ROWS.map((row) => (
        <span key={row[0]} className={styles.row}>
          {row.map((key) => (
            <span key={key} className={styles.item}>
              <kbd>{key}</kbd>
              {t(`places.${key}`)}
            </span>
          ))}
        </span>
      ))}
    </div>
  )
}
