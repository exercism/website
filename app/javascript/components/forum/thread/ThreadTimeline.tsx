import React, { type ReactNode } from 'react'
import { Avatar } from '@/components/common/Avatar'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { pluralize } from '@/utils/forum/format'
import { isHiddenPost } from '@/utils/forum/hidden-post'
import { userOrDeleted } from '@/utils/forum/users'
import { fromNow } from '@/utils/time'
import styles from './ThreadTimeline.module.css'

/**
 * How the thread went: who started it, the replies in between, and who replied
 * last. It can only say how many people wrote the replies in between when every
 * post is on the page.
 */
export function ThreadTimeline({
  thread,
  allPosts,
}: {
  thread: ForumThread
  allPosts?: ForumPost[]
}) {
  // Everything but the first post and the last reply.
  const between = thread.postsCount - 2
  const people = allPosts && countAuthors(allPosts)

  return (
    <ol className={styles.timeline}>
      <Person user={thread.author} did="started it" at={thread.createdAt} />
      {between > 0 && (
        <li>
          <span className={styles.dot} aria-hidden="true" />
          <span>
            {people
              ? `${pluralize(between, 'reply', 'replies')} from ${pluralize(
                  people,
                  'person',
                  'people'
                )}`
              : pluralize(between, 'more reply', 'more replies')}
          </span>
        </li>
      )}
      {thread.postsCount > 1 && (
        <Person
          user={thread.lastPoster}
          did="replied"
          at={thread.lastPostedAt}
        />
      )}
    </ol>
  )
}

function Person({
  user,
  did,
  at,
}: {
  user: ForumThread['author']
  did: ReactNode
  at: string
}) {
  const { handle, avatarUrl } = userOrDeleted(user)
  return (
    <li>
      <Avatar src={avatarUrl} className={styles.avatar} />
      <span className={styles.text}>
        <strong>{handle}</strong> {did}
        {/* The text depends on the current time, so the browser's can differ
            from the server's. */}
        <time
          dateTime={at}
          title={new Date(at).toUTCString()}
          suppressHydrationWarning
        >
          {fromNow(at)}
        </time>
      </span>
    </li>
  )
}

// The people who wrote the replies between the first post and the last reply.
function countAuthors(posts: ForumPost[]): number {
  const replies = posts
    .filter((post) => !post.isDeleted && !isHiddenPost(post))
    .slice(1, -1)
  return new Set(replies.map((post) => userOrDeleted(post.author).handle)).size
}
