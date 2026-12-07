import React, { type CSSProperties, type ReactNode } from 'react'
import { Link } from '@inertiajs/react'
import { ExerciseIcon } from '@/components/common/ExerciseIcon'
import { TrackIcon } from '@/components/common/TrackIcon'
import type {
  ForumPost,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import {
  PLACEHOLDER_OTHER_WATCHERS,
  placeholderIconUrl,
} from '@/utils/forum/placeholders'
import { threadListPath } from '@/utils/forum/urls'
import { CategoryIcon } from '../categories/CategoryIcon'
import { categoryKind, categoryToneClass } from '../categories/category-tone'
import fields from '../common/Fields.module.css'
import { ArrowDownIcon } from '../icons'
import { PostLink } from './PostLink'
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
 * The box beside the thread: the exercise, track or category it is about, its status and
 * category, how it went, and its numbers. Moderators can also change the
 * category, track and exercise here, and close or pin the thread. On a phone it
 * is above the first post.
 */
export function ThreadGlance({
  thread,
  viewerState,
  moderation,
  allPosts,
}: GlanceProps) {
  const { category } = thread
  const watchers =
    PLACEHOLDER_OTHER_WATCHERS + (viewerState?.isWatching ? 1 : 0)

  return (
    <section aria-labelledby="glance-title" className={styles.glance}>
      <h2 id="glance-title" className="sr-only">
        Thread at a glance
      </h2>
      <Subject thread={thread} />
      <dl className={styles.list}>
        <dt>Status:</dt>
        <dd className={styles.status}>
          <span>
            {thread.resolutionPost ? (
              <span className={styles.solved}>Solved</span>
            ) : (
              'Unsolved'
            )}
            {thread.isClosed && ' · Closed'}
          </span>
          {thread.resolutionPost && (
            <PostLink
              thread={thread}
              number={thread.resolutionPost.number}
              className={styles.jump}
            >
              <ArrowDownIcon className={styles.jumpIcon} />
              Jump to answer
            </PostLink>
          )}
        </dd>
        <dt>Category:</dt>
        <dd>
          <Link href={threadListPath({ category })}>
            {category.parent
              ? `${category.parent.name} › ${category.name}`
              : category.name}
          </Link>
        </dd>
      </dl>
      <ThreadTimeline thread={thread} allPosts={allPosts} />
      <dl className={styles.numbers}>
        <Figure value={thread.postsCount} one="post" many="posts" />
        <Figure value={thread.viewsCount} one="view" many="views" />
        <Figure value={thread.likesCount} one="like" many="likes" />
        <Figure value={watchers} one="watching" many="watching" />
      </dl>
      {moderation && (
        <dl className={`${styles.editor} ${fields.compact}`}>
          <ThreadKeysEditor thread={thread} moderation={moderation} />
        </dl>
      )}
    </section>
  )
}

// What the thread is about: its exercise, or its track, or its category. A
// category's name can be long, so its box is more compact.
function Subject({
  thread: { category, track, exercise },
}: {
  thread: ForumThread
}) {
  if (!track) {
    return (
      <Link
        href={threadListPath({ category })}
        className={`${styles.subject} ${categoryToneClass(category)}`}
      >
        <span className={styles.categoryIcon}>
          <CategoryIcon kind={categoryKind(category)} />
        </span>
        <span className={styles.subjectText}>
          <span className={styles.subjectKind}>
            {category.parent?.name ?? 'Forum category'}
          </span>
          <span className={styles.categoryName}>{category.name}</span>
        </span>
        <span className={styles.categoryArrow} aria-hidden="true">
          →
        </span>
      </Link>
    )
  }

  const trackIcon = placeholderIconUrl('tracks', track.slug)
  if (!exercise) {
    return (
      <a
        href={`/tracks/${track.slug}`}
        className={styles.subject}
        style={trackTone(track.slug)}
      >
        <TrackIcon
          iconUrl={trackIcon}
          title={track.title}
          className={styles.subjectIcon}
        />
        <SubjectText title={track.title}>Language track</SubjectText>
      </a>
    )
  }
  return (
    <a
      href={`/tracks/${track.slug}/exercises/${exercise.slug}`}
      className={`${styles.subject} ${styles.exercise}`}
    >
      <ExerciseIcon
        iconUrl={placeholderIconUrl('exercises', exercise.slug)}
        className={styles.subjectIcon}
      />
      <SubjectText title={exercise.title}>
        <TrackIcon
          iconUrl={trackIcon}
          title={track.title}
          className={styles.trackIcon}
        />
        {track.title} exercise
      </SubjectText>
    </a>
  )
}

// The track's own colour (app/css/ui-kit), or the site's purple for a track
// without one.
function trackTone(slug: string): CSSProperties {
  return {
    '--tone': `rgb(var(--track-color-${slug}, 96, 79, 205))`,
  } as CSSProperties
}

function SubjectText({
  title,
  children,
}: {
  title: string
  children: ReactNode
}) {
  return (
    <>
      <span className={styles.subjectText}>
        <span className={styles.subjectTitle}>{title}</span>
        <span className={styles.subjectKind}>{children}</span>
      </span>
      <span className={styles.open}>
        Open <span aria-hidden="true">→</span>
      </span>
    </>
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
