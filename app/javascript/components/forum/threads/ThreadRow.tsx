import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumThreadSummary, ThreadState } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { CategoryLabel } from '../categories/CategoryLabel'
import { TrackLabel } from './TrackLabel'
import { ThreadStateMarker } from './ThreadStateMarker'
import styles from './ThreadRow.module.css'

interface ThreadRowProps {
  thread: ForumThreadSummary
  // Undefined for a signed-out visitor.
  state?: ThreadState
  showCategory: boolean
}

export function ThreadRow({ thread, state, showCategory }: ThreadRowProps) {
  const replies = Math.max(thread.postsCount - 1, 0)
  const author = userOrDeleted(thread.author)
  const lastPoster = thread.lastPoster ?? author

  return (
    <div className={styles.row} role="row" data-thread-id={thread.id}>
      <div className={styles.main} role="cell">
        <Avatar
          src={author.avatarUrl}
          className="w-[36px] h-[36px] flex-shrink-0"
        />
        <div className={styles.text}>
          <div className={styles.titleLine}>
            {thread.isPinned && <span className={styles.flag}>Pinned</span>}
            {thread.isResolved && (
              <span className={`${styles.flag} ${styles.resolved}`}>
                Resolved
              </span>
            )}
            {thread.isClosed && <span className={styles.flag}>Closed</span>}
            <Link href={threadPath(thread)} className={styles.title}>
              {thread.title}
            </Link>
            <ThreadStateMarker thread={thread} state={state} />
          </div>
          <div className={styles.meta}>
            {showCategory && <CategoryLabel category={thread.category} />}
            <TrackLabel track={thread.track} />
            <span className={styles.author}>Started by {author.handle}</span>
          </div>
        </div>
      </div>
      <div className={styles.stat} role="cell">
        <span className={styles.statValue}>{formatCount(replies)}</span>
        <span className={styles.statLabel}>
          {' '}
          {replies === 1 ? 'reply' : 'replies'}
        </span>
      </div>
      <div className={styles.stat} role="cell">
        <span className={styles.statValue}>
          {formatCount(thread.viewsCount)}
        </span>
        <span className={styles.statLabel}>
          {' '}
          {thread.viewsCount === 1 ? 'view' : 'views'}
        </span>
      </div>
      <div
        className={styles.activity}
        role="cell"
        title={`Last post by ${lastPoster.handle}`}
      >
        <RelativeTime iso={thread.lastPostedAt} />
      </div>
    </div>
  )
}
