import React from 'react'
import { Link } from '@inertiajs/react'
import type { ForumThread } from '@/components/forum/types'
import { pluralize } from '@/utils/forum/format'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadPath } from '@/utils/forum/urls'
import { CategoryLabel } from '../categories/CategoryLabel'
import { TagPill } from '../tags/TagPill'
import styles from './ThreadHeader.module.css'

export function ThreadHeader({ thread }: { thread: ForumThread }) {
  return (
    <header className={styles.header}>
      <h1 className={styles.title}>{thread.title}</h1>
      <div className={styles.meta}>
        <CategoryLabel category={thread.category} />
        {thread.tags.map((tag) => (
          <TagPill key={tag} tag={tag} />
        ))}
        <span className={styles.stats}>
          {pluralize(Math.max(thread.posts_count - 1, 0), 'reply', 'replies')} ·{' '}
          {pluralize(thread.views_count, 'view')} ·{' '}
          {pluralize(thread.likes_count, 'like')}
        </span>
      </div>
      {thread.resolution_post && (
        <Link
          href={threadPath(thread, thread.resolution_post.number)}
          only={THREAD_POSTS_PROPS}
          className={styles.resolved}
        >
          Resolved: jump to the resolution
        </Link>
      )}
      {thread.is_closed && (
        <p className={styles.closed}>
          This thread is closed. New replies are not allowed.
        </p>
      )}
    </header>
  )
}
