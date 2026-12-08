import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { StatusTag } from '@/components/forum/common/StatusTag'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumThreadSummary, ThreadState } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { CategoryLabel } from '../categories/CategoryLabel'
import { PinIcon } from '../icons'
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
  // Who started the thread, and who posted last if that is someone else. The
  // list doesn't get the other people in the thread yet.
  const people =
    lastPoster.handle === author.handle ? [author] : [author, lastPoster]

  return (
    <div className={styles.row} role="row" data-thread-id={thread.id}>
      <div className={styles.main} role="cell">
        <div className={styles.titleLine}>
          {thread.isPinned && (
            <span
              role="img"
              aria-label="Pinned"
              title="Pinned"
              className={styles.pin}
            >
              <PinIcon />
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
          <StatusTag isSolved={thread.isResolved} />
          <span className={styles.author}>Started by {author.handle}</span>
        </div>
      </div>
      <div className={styles.people} role="cell">
        {people.map(({ handle, avatarUrl }) => (
          <span key={handle} title={handle}>
            <Avatar src={avatarUrl} className={styles.avatar} />
            <span className="sr-only">{handle}</span>
          </span>
        ))}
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
        <RelativeTime iso={thread.lastPostedAt} compact />
      </div>
    </div>
  )
}
