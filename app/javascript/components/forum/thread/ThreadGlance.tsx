import React from 'react'
import { Link } from '@inertiajs/react'
import type { ForumPost, ThreadsShowProps } from '@/components/forum/types'
import { threadListPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ActionTip } from '../common/ActionTip'
import { StatusTag } from '../common/StatusTag'
import { LockIcon } from '../icons'
import { ExerciseLink } from './ExerciseLink'
import { ModeratorControls } from './ModeratorControls'
import { ThreadNumbers } from './ThreadNumbers'
import { ThreadTimeline } from './ThreadTimeline'
import box from './SidebarBox.module.css'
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
 * second box, to change the category, track and exercise, and to lock or pin
 * the thread. Under 960px wide these are below the posts and the Reply button,
 * and on a phone only the moderators' box shows, as readers would only find the
 * rest after scrolling past every post.
 */
export function ThreadGlance({
  thread,
  viewerState,
  moderation,
  allPosts,
}: GlanceProps) {
  const { t } = useAppTranslation('components/forum/thread/ThreadGlance.tsx')
  const { category, track, exercise, locale, localeName } = thread

  return (
    <>
      <div className={styles.glance} data-phone-hidden>
        <ThreadNumbers thread={thread} />
        <section aria-labelledby="glance-title" className={box.box}>
          <div className={styles.head}>
            <h2 id="glance-title" className={box.title}>
              {t('title')}
            </h2>
            <span className={styles.tags}>
              {thread.isLocked && (
                <ActionTip label={t('locked')}>
                  <span
                    className={styles.lock}
                    role="img"
                    aria-label={t('locked')}
                    tabIndex={0}
                  >
                    <LockIcon />
                  </span>
                </ActionTip>
              )}
              <StatusTag isResolved={thread.resolutionPost !== null} />
            </span>
          </div>
          {track && exercise && (
            <ExerciseLink track={track} exercise={exercise} />
          )}
          {track && !exercise && (
            <dl className={styles.list}>
              <dt>{t('track')}</dt>
              <dd>
                {category.isTrackSpecific ? (
                  <Link href={threadListPath({ category, track: track.slug })}>
                    {track.title}
                  </Link>
                ) : (
                  track.title
                )}
              </dd>
            </dl>
          )}
          {locale && (
            <dl className={styles.list}>
              <dt>{t('language')}</dt>
              <dd>
                <Link href={threadListPath({ category, locale })}>
                  {localeName ?? locale}
                </Link>
              </dd>
            </dl>
          )}
          <ThreadTimeline thread={thread} allPosts={allPosts} />
        </section>
      </div>
      {moderation && (
        <ModeratorControls
          thread={thread}
          moderation={moderation}
          postsToCheck={moderation.postsToCheck}
        />
      )}
    </>
  )
}
