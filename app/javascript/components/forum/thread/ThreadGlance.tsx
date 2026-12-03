import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import type { ForumThread, ThreadsShowProps } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { joinNames } from '@/utils/forum/format'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath, threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { RelativeTime } from '../common/RelativeTime'
import { ThreadKeysEditor } from './ThreadKeysEditor'
import { WatchButton } from './WatchButton'
import styles from './ThreadGlance.module.css'

type GlanceProps = Pick<
  ThreadsShowProps,
  'thread' | 'participants' | 'viewerState' | 'moderation'
>

/**
 * The box beside the thread: where it belongs, its status and numbers, who
 * is in it, and the Watch button. Moderators change the category, track and
 * exercise here. On a phone it is a compact block above the first post.
 */
export function ThreadGlance({
  thread,
  participants,
  viewerState,
  moderation,
}: GlanceProps) {
  const viewer = useViewer()
  const author = userOrDeleted(thread.author)
  const lastPoster = userOrDeleted(thread.lastPoster)

  return (
    <section aria-labelledby="glance-title" className={styles.glance}>
      <h2 id="glance-title" className={styles.title}>
        Thread at a glance
      </h2>
      {moderation && (
        <dl className={styles.editor}>
          <ThreadKeysEditor thread={thread} moderation={moderation} />
        </dl>
      )}
      <dl className={styles.list}>
        {!moderation && <Keys thread={thread} />}
        <dt>Status</dt>
        <dd>
          {thread.resolutionPost ? (
            <>
              <span className={styles.resolved}>Resolved</span> ·{' '}
              <Link
                href={threadPath(thread, thread.resolutionPost.number)}
                only={THREAD_POSTS_PROPS}
              >
                Jump to it
              </Link>
            </>
          ) : (
            'Unresolved'
          )}
          {thread.isClosed && ' · Closed'}
        </dd>
      </dl>
      <hr className={styles.divider} />
      <dl className={styles.list}>
        <dt>Started by</dt>
        <dd className={styles.person}>
          <Avatar src={author.avatarUrl} className={styles.smallAvatar} />
          <span>
            {author.handle}, <RelativeTime iso={thread.createdAt} />
          </span>
        </dd>
        <dt>Posts</dt>
        <dd>{thread.postsCount}</dd>
        <dt>Views</dt>
        <dd>{thread.viewsCount}</dd>
        <dt>Likes</dt>
        <dd>{thread.likesCount}</dd>
        <dt>Last post</dt>
        <dd>
          {lastPoster.handle}, <RelativeTime iso={thread.lastPostedAt} />
        </dd>
        {participants.length > 0 && (
          <>
            <dt>People</dt>
            <dd>
              <ul
                className={styles.people}
                aria-label={joinNames(participants.map((p) => p.handle))}
              >
                {participants.map((person) => (
                  <li key={person.handle} title={person.handle}>
                    <Avatar
                      src={person.avatarUrl}
                      className={styles.personAvatar}
                    />
                  </li>
                ))}
              </ul>
            </dd>
          </>
        )}
      </dl>
      {viewer && viewerState && (
        <WatchButton threadId={thread.id} isWatching={viewerState.isWatching} />
      )}
    </section>
  )
}

// The category, track and exercise, as links.
function Keys({ thread }: { thread: ForumThread }) {
  const { category, track, exercise } = thread
  return (
    <>
      <dt>Category</dt>
      <dd>
        <Link href={threadListPath({ category })}>
          {category.parent
            ? `${category.parent.name} › ${category.name}`
            : category.name}
        </Link>
      </dd>
      <dt>Track</dt>
      <dd>
        <Link
          href={threadListPath({ category, track: track?.slug ?? 'general' })}
        >
          {track ? track.title : 'General'}
        </Link>
      </dd>
      {track && exercise && (
        <>
          <dt>Exercise</dt>
          <dd>
            <a href={`/tracks/${track.slug}/exercises/${exercise.slug}`}>
              {exercise.title}
            </a>
          </dd>
        </>
      )}
    </>
  )
}
