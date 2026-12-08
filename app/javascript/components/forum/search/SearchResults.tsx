import React from 'react'
import { Link } from '@inertiajs/react'
import { StatusTag } from '@/components/forum/common/StatusTag'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumSearchResult } from '@/components/forum/types'
import { threadPath } from '@/utils/forum/urls'
import { CategoryLabel } from '../categories/CategoryLabel'
import { TrackLabel } from '../threads/TrackLabel'
import styles from './SearchResults.module.css'

export function SearchResults({ results }: { results: ForumSearchResult[] }) {
  return (
    <ol className={styles.results}>
      {results.map(({ thread, post }) => (
        <li key={thread.id} className={styles.result}>
          <Link
            href={threadPath(thread, post?.number)}
            className={styles.title}
          >
            {thread.title}
          </Link>
          <div className={styles.meta}>
            <CategoryLabel category={thread.category} />
            <TrackLabel track={thread.track} />
            {thread.isResolved && <StatusTag isSolved />}
            <span className={styles.date}>
              <RelativeTime iso={thread.lastPostedAt} />
            </span>
          </div>
          {post && <p className={styles.excerpt}>{post.excerpt}</p>}
        </li>
      ))}
    </ol>
  )
}
