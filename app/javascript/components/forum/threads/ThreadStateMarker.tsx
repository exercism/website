import React from 'react'
import type { ThreadState } from '@/components/forum/types'
import { ActionTip } from '../common/ActionTip'
import styles from './ThreadStateMarker.module.css'

// "New" for a thread the user has never opened, or the number of unread posts. The tooltip says what the number is.
export function ThreadStateMarker({ state }: { state?: ThreadState }) {
  if (!state) {
    return null
  }
  if (state.isNew) {
    return <span className={styles.new}>New</span>
  }
  if (state.unreadCount > 0) {
    const label = `${state.unreadCount} unread ${
      state.unreadCount === 1 ? 'post' : 'posts'
    }`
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
