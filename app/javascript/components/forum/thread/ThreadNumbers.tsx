import React from 'react'
import type { ThreadsShowProps } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { PLACEHOLDER_OTHER_WATCHERS } from '@/utils/forum/placeholders'
import styles from './ThreadNumbers.module.css'

// The thread's posts, views, likes and watchers, above "Thread at a glance".
export function ThreadNumbers({
  thread,
  viewerState,
}: Pick<ThreadsShowProps, 'thread' | 'viewerState'>) {
  const watchers =
    PLACEHOLDER_OTHER_WATCHERS + (viewerState?.isWatching ? 1 : 0)

  return (
    <dl className={styles.numbers}>
      <Figure value={thread.postsCount} one="post" many="posts" />
      <Figure value={thread.viewsCount} one="view" many="views" />
      <Figure value={thread.likesCount} one="like" many="likes" />
      <Figure value={watchers} one="watching" many="watching" />
    </dl>
  )
}

function Figure({
  value,
  one,
  many,
}: {
  value: number
  one: string
  many: string
}) {
  return (
    <div>
      <dt>{value === 1 ? one : many}</dt>
      <dd>{formatCount(value)}</dd>
    </div>
  )
}
