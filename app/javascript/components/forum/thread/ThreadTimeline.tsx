import React from 'react'
import { Trans } from 'react-i18next'
import { Avatar } from '@/components/common/Avatar'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { isHiddenPost } from '@/utils/forum/hidden-post'
import { userOrDeleted } from '@/utils/forum/users'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { RelativeTime } from '../common/RelativeTime'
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
  const { t } = useAppTranslation('components/forum/thread/ThreadTimeline.tsx')
  // A thread can count a reply while its stored last post is still the opening
  // post. Then nobody is named as replying.
  const replied = thread.postsCount > 1 && thread.isLastPostReply
  // Everything but the first post and the last reply.
  const between = replied ? thread.postsCount - 2 : 0
  const people = allPosts && countAuthors(allPosts)

  return (
    <ol className={styles.timeline}>
      <Person user={thread.author} started at={thread.createdAt} />
      {between > 0 && (
        <li>
          <span className={styles.dot} aria-hidden="true" />
          <span>
            {people
              ? t('repliesFromPeople', {
                  replies: t('replies', {
                    count: between,
                    formattedCount: formatCount(between),
                  }),
                  people: t('people', {
                    count: people,
                    formattedCount: formatCount(people),
                  }),
                })
              : t('moreReplies', {
                  count: between,
                  formattedCount: formatCount(between),
                })}
          </span>
        </li>
      )}
      {replied && (
        <Person
          user={thread.lastPoster}
          started={false}
          at={thread.lastPostedAt}
        />
      )}
    </ol>
  )
}

function Person({
  user,
  started,
  at,
}: {
  user: ForumThread['author']
  // Whether the user started the thread, or replied last.
  started: boolean
  at: string
}) {
  const { t } = useAppTranslation('components/forum/thread/ThreadTimeline.tsx')

  // The server leaves out the starter while others see the opening post as
  // being checked, so nobody is named, not even to the author.
  if (started && !user) {
    return (
      <li>
        <span className={styles.dot} aria-hidden="true" />
        <span className={styles.text}>
          {t('threadStarted')}
          <RelativeTime iso={at} long />
        </span>
      </li>
    )
  }

  const { handle, avatarUrl } = userOrDeleted(user)
  return (
    <li>
      <Avatar src={avatarUrl} className={styles.avatar} />
      <span className={styles.text}>
        <Trans
          i18nKey={started ? 'startedIt' : 'replied'}
          ns="components/forum/thread/ThreadTimeline.tsx"
          values={{ handle }}
          components={{ strong: <strong /> }}
        />
        <RelativeTime iso={at} long />
      </span>
    </li>
  )
}

// The people who wrote the replies between the first post and the last reply.
function countAuthors(posts: ForumPost[]): number {
  const replies = posts.filter((post) => !isHiddenPost(post)).slice(1, -1)
  return new Set(replies.map((post) => userOrDeleted(post.author).handle)).size
}
