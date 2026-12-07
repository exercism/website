import React from 'react'
import { Link } from '@inertiajs/react'
import { ExerciseIcon } from '@/components/common/ExerciseIcon'
import { TrackIcon } from '@/components/common/TrackIcon'
import type {
  ForumExercise,
  ForumPost,
  ForumTrack,
  ThreadsShowProps,
} from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import {
  PLACEHOLDER_OTHER_WATCHERS,
  placeholderIconUrl,
} from '@/utils/forum/placeholders'
import { threadListPath } from '@/utils/forum/urls'
import fields from '../common/Fields.module.css'
import { ShieldIcon } from '../icons'
import { ThreadKeysEditor } from './ThreadKeysEditor'
import { ThreadTimeline } from './ThreadTimeline'
import styles from './ThreadGlance.module.css'

type GlanceProps = Pick<
  ThreadsShowProps,
  'thread' | 'viewerState' | 'moderation'
> & {
  // All of the thread's posts, or undefined if they take more than one page.
  allPosts?: ForumPost[]
}

/**
 * Beside the thread: its numbers, then a box with the exercise it is about, its
 * status and how it went. Its category is in the breadcrumbs. Moderators have a
 * second box, to change the category, track and exercise, and to close or pin
 * the thread. On a phone these are above the first post.
 */
export function ThreadGlance({
  thread,
  viewerState,
  moderation,
  allPosts,
}: GlanceProps) {
  const { category, track, exercise } = thread
  const watchers =
    PLACEHOLDER_OTHER_WATCHERS + (viewerState?.isWatching ? 1 : 0)

  return (
    <>
      <dl className={styles.numbers}>
        <Figure value={thread.postsCount} one="post" many="posts" />
        <Figure value={thread.viewsCount} one="view" many="views" />
        <Figure value={thread.likesCount} one="like" many="likes" />
        <Figure value={watchers} one="watching" many="watching" />
      </dl>
      <section aria-labelledby="glance-title" className={styles.glance}>
        <div className={styles.head}>
          <h2 id="glance-title" className={styles.title}>
            Thread at a glance
          </h2>
          <span className={styles.tags}>
            {thread.isClosed && <span className={styles.tag}>Closed</span>}
            <span
              className={`${styles.tag} ${
                thread.resolutionPost ? styles.solved : styles.unsolved
              }`}
            >
              {thread.resolutionPost ? 'Solved' : 'Unsolved'}
            </span>
          </span>
        </div>
        {track && exercise && (
          <ExerciseLink track={track} exercise={exercise} />
        )}
        {track && !exercise && (
          <dl className={styles.list}>
            <dt>Track:</dt>
            <dd>
              <Link href={threadListPath({ category, track: track.slug })}>
                {track.title}
              </Link>
            </dd>
          </dl>
        )}
        <ThreadTimeline thread={thread} allPosts={allPosts} />
      </section>
      {moderation && (
        <section aria-labelledby="moderators-title" className={styles.glance}>
          <h2 id="moderators-title" className={styles.title}>
            <ShieldIcon className={styles.titleIcon} />
            Info for Moderators
          </h2>
          <dl className={`${styles.editor} ${fields.compact}`}>
            <ThreadKeysEditor thread={thread} moderation={moderation} />
          </dl>
        </section>
      )}
    </>
  )
}

// The exercise the thread is about, as one big link.
function ExerciseLink({
  track,
  exercise,
}: {
  track: ForumTrack
  exercise: ForumExercise
}) {
  return (
    <a
      href={`/tracks/${track.slug}/exercises/${exercise.slug}`}
      className={styles.exercise}
    >
      <ExerciseIcon
        iconUrl={placeholderIconUrl('exercises', exercise.slug)}
        className={styles.exerciseIcon}
      />
      <span className={styles.exerciseText}>
        <span className={styles.exerciseTitle}>{exercise.title}</span>
        <span className={styles.exerciseTrack}>
          <TrackIcon
            iconUrl={placeholderIconUrl('tracks', track.slug)}
            title={track.title}
            className={styles.trackIcon}
          />
          {track.title} exercise
        </span>
      </span>
      <span className={styles.open}>
        Open <span aria-hidden="true">→</span>
      </span>
    </a>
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
