import React from 'react'
import type { ThreadState } from '@/components/forum/types'
import { ActionTip } from '../common/ActionTip'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ThreadStateMarker.module.css'

// "New" for a thread the user has never opened, or the number of unread posts. The tooltip says what the number is.
export function ThreadStateMarker({ state }: { state?: ThreadState }) {
  const { t } = useAppTranslation(
    'components/forum/threads/ThreadStateMarker.tsx'
  )

  if (!state) {
    return null
  }
  if (state.isNew) {
    return <span className={styles.new}>{t('new')}</span>
  }
  if (state.unreadCount > 0) {
    const label = t('unreadPosts', { count: state.unreadCount })
    return (
      <ActionTip label={label}>
        <span role="img" className={styles.unread} aria-label={label}>
          {state.unreadCount}
        </span>
      </ActionTip>
    )
  }
  return null
}
