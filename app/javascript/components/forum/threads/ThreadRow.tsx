import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumThreadSummary, ThreadState } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { CategoryLabel } from '../categories/CategoryLabel'
import { TagPill } from '../tags/TagPill'
import { ThreadStateMarker } from './ThreadStateMarker'
import styles from './ThreadRow.module.css'

interface ThreadRowProps {
  thread: ForumThreadSummary
  // Undefined for a signed-out visitor.
  state?: ThreadState
  showCategory: boolean
}

export function ThreadRow({ thread, state, showCategory }: ThreadRowProps) {
  const replies = Math.max(thread.posts_count - 1, 0)
  const author = userOrDeleted(thread.author)
  const lastPoster = thread.last_poster ?? author

  return (
    <div className={styles.row} role="row" data-thread-id={thread.id}>
      <div className={styles.main} role="cell">
        <Avatar
          src={author.avatar_url}
          className="w-[36px] h-[36px] flex-shrink-0"
        />
        <div className={styles.text}>
          <div className={styles.titleLine}>
            {thread.is_pinned && <span className={styles.flag}>Pinned</span>}
            {thread.is_resolved && (
              <span className={`${styles.flag} ${styles.resolved}`}>
                Resolved
              </span>
            )}
            {thread.is_closed && <span className={styles.flag}>Closed</span>}
            <Link href={threadPath(thread)} className={styles.title}>
              {thread.title}
            </Link>
            <ThreadStateMarker thread={thread} state={state} />
          </div>
          <div className={styles.meta}>
            {showCategory && <CategoryLabel category={thread.category} />}
            {thread.tags.map((tag) => (
              <TagPill key={tag} tag={tag} />
            ))}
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
          {formatCount(thread.views_count)}
        </span>
        <span className={styles.statLabel}>
          {' '}
          {thread.views_count === 1 ? 'view' : 'views'}
        </span>
      </div>
      <div
        className={styles.activity}
        role="cell"
        title={`Last post by ${lastPoster.handle}`}
      >
        <RelativeTime iso={thread.last_posted_at} />
      </div>
    </div>
  )
}
