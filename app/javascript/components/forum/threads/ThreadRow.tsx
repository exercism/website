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
import { TrackLabel } from '../common/TrackLabel'
import { PinIcon } from '../icons'
import { ThreadStateMarker } from './ThreadStateMarker'
import styles from './ThreadRow.module.css'

interface ThreadRowProps {
  thread: ForumThreadSummary
  // Undefined for a signed-out visitor.
  state?: ThreadState
}

// The whole row is one link, to the thread.
export function ThreadRow({ thread, state }: ThreadRowProps) {
  const replies = Math.max(thread.postsCount - 1, 0)
  const author = userOrDeleted(thread.author)
  const lastPoster = thread.lastPoster ?? author
  // Who started the thread, and who posted last if that is someone else. The
  // list doesn't get the other people in the thread yet.
  const people =
    lastPoster.handle === author.handle ? [author] : [author, lastPoster]

  return (
    <li className={styles.item} data-thread-id={thread.id}>
      <Link
        href={threadPath(thread, firstUnread(state))}
        className={styles.row}
      >
        <div className={styles.main}>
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
            {thread.isClosed && <span className={styles.closed}>Closed</span>}
            <span className={styles.title}>{thread.title}</span>
            <ThreadStateMarker state={state} />
          </div>
          <div className={styles.meta}>
            <CategoryLabel category={thread.category} />
            <TrackLabel track={thread.track} />
            {thread.isResolved && <StatusTag isSolved />}
            <span className={styles.author}>Started by {author.handle}</span>
          </div>
        </div>
        <div className={styles.people}>
          {people.map(({ handle, avatarUrl }) => (
            <span key={handle} title={handle}>
              <Avatar src={avatarUrl} className={styles.avatar} />
              <span className="sr-only">{handle}</span>
            </span>
          ))}
        </div>
        <div className={styles.stat}>
          <span className={styles.statValue}>{formatCount(replies)}</span>
          <span className={styles.statLabel}>
            {' '}
            {replies === 1 ? 'reply' : 'replies'}
          </span>
        </div>
        <div className={styles.stat}>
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
          title={`Last post by ${lastPoster.handle}`}
        >
          <RelativeTime iso={thread.lastPostedAt} compact />
        </div>
      </Link>
    </li>
  )
}

// A thread with unread posts opens at the first of them.
function firstUnread(state?: ThreadState): number | undefined {
  return state && !state.isNew && state.unreadCount > 0
    ? (state.lastReadPostNumber ?? 0) + 1
    : undefined
}
