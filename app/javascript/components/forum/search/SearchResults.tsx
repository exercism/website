import React from 'react'
import { Link } from '@inertiajs/react'
import { StatusTag } from '@/components/forum/common/StatusTag'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumSearchResult } from '@/components/forum/types'
import { threadPath } from '@/utils/forum/urls'
import { CategoryLabel } from '../categories/CategoryLabel'
import { TrackLabel } from '../threads/TrackLabel'
import styles from './SearchResults.module.css'

// Each result is one link, to the matching post.
export function SearchResults({ results }: { results: ForumSearchResult[] }) {
  return (
    <ol className={styles.results}>
      {results.map(({ thread, post }) => (
        <li key={thread.id}>
          <Link
            href={threadPath(thread, post?.number)}
            className={styles.result}
          >
            <span className={styles.title}>{thread.title}</span>
            <span className={styles.meta}>
              <CategoryLabel category={thread.category} />
              <TrackLabel track={thread.track} />
              {thread.isResolved && <StatusTag isSolved />}
              <span className={styles.date}>
                <RelativeTime iso={thread.lastPostedAt} />
              </span>
            </span>
            {post && <span className={styles.excerpt}>{post.excerpt}</span>}
          </Link>
        </li>
      ))}
    </ol>
  )
}
