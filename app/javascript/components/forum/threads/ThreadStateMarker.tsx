import React from 'react'
import { Link } from '@inertiajs/react'
import type { ForumThreadSummary, ThreadState } from '@/components/forum/types'
import { threadPath } from '@/utils/forum/urls'
import styles from './ThreadStateMarker.module.css'

// "New" for a thread the user has never opened, or the number of unread posts,
// linking to the first one.
export function ThreadStateMarker({
  thread,
  state,
}: {
  thread: Pick<ForumThreadSummary, 'id' | 'slug'>
  state?: ThreadState
}) {
  if (!state) {
    return null
  }
  if (state.is_new) {
    return <span className={styles.new}>New</span>
  }
  if (state.unread_count > 0) {
    const firstUnread = (state.last_read_post_number ?? 0) + 1
    return (
      <Link
        href={threadPath(thread, firstUnread)}
        className={styles.unread}
        aria-label={`${state.unread_count} unread posts`}
      >
        {state.unread_count}
      </Link>
    )
  }
  return null
}
