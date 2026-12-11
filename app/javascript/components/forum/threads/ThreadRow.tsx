import React from 'react'
import { Trans } from 'react-i18next'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { StatusTag } from '@/components/forum/common/StatusTag'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumThreadSummary, ThreadState } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { CategoryLabel } from '../categories/CategoryLabel'
import { ThreadTitle } from '../common/ThreadTitle'
import { TrackLabel } from '../common/TrackLabel'
import { PinIcon } from '../icons'
import { ThreadStateMarker } from './ThreadStateMarker'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ThreadRow.module.css'

interface ThreadRowProps {
  thread: ForumThreadSummary
  // Undefined for a signed-out visitor.
  state?: ThreadState
}

// The whole row is one link, to the thread.
export function ThreadRow({ thread, state }: ThreadRowProps) {
  const { t } = useAppTranslation('components/forum/threads/ThreadRow.tsx')
  const replies = Math.max(thread.postsCount - 1, 0)
  // Null while others can't see the opening post, so the row names nobody.
  const author = thread.author
  const lastPoster = userOrDeleted(thread.lastPoster ?? author)
  // Up to five: the starter, the people who posted most, and the last poster.
  const people =
    thread.participants.length > 0 || !author ? thread.participants : [author]

  return (
    <li className={styles.item} data-thread-id={thread.id}>
      <Link
        href={threadPath(thread, firstUnread(state))}
        className={styles.row}
      >
        <div className={styles.main}>
          <div className={styles.titleLine}>
            {thread.isPinned && (
              <span
                role="img"
                aria-label={t('pinned')}
                title={t('pinned')}
                className={styles.pin}
              >
                <PinIcon />
              </span>
            )}
            {thread.isLocked && (
              <span className={styles.locked}>{t('locked')}</span>
            )}
            <ThreadTitle html={thread.titleHtml} className={styles.title} />
            <ThreadStateMarker state={state} />
          </div>
          <div className={styles.meta}>
            <CategoryLabel category={thread.category} />
            <TrackLabel track={thread.track} />
            {thread.isResolved && <StatusTag isResolved />}
            {author && (
              <span className={styles.author}>
                {t('startedBy', { handle: author.handle })}
              </span>
            )}
          </div>
        </div>
        {/* On a phone, who started it leads the line of counts. */}
        {author && (
          <div className={styles.phoneAuthor}>
            <Trans
              ns="components/forum/threads/ThreadRow.tsx"
              i18nKey="startedByWithAvatar"
              values={{ handle: author.handle }}
              components={{
                avatar: (
                  <Avatar
                    src={author.avatarUrl}
                    className={styles.phoneAvatar}
                  />
                ),
              }}
            />
          </div>
        )}
        <div className={styles.people}>
          {people.map(({ handle, avatarUrl }) => (
            <span key={handle} title={handle}>
              <Avatar src={avatarUrl} className={styles.avatar} />
              <span className="sr-only">{handle}</span>
            </span>
          ))}
        </div>
        <div className={styles.stat}>
          <Trans
            ns="components/forum/threads/ThreadRow.tsx"
            i18nKey="replies"
            count={replies}
            values={{ formattedCount: formatCount(replies) }}
            components={STAT_PARTS}
          />
        </div>
        <div className={styles.stat}>
          <Trans
            ns="components/forum/threads/ThreadRow.tsx"
            i18nKey="views"
            count={thread.viewsCount}
            values={{ formattedCount: formatCount(thread.viewsCount) }}
            components={STAT_PARTS}
          />
        </div>
        <div
          className={styles.activity}
          title={t('lastPostBy', { handle: lastPoster.handle })}
        >
          <RelativeTime iso={thread.lastPostedAt} compact />
        </div>
      </Link>
    </li>
  )
}

// The number is shown, and the word is only for screen readers on wide screens,
// where the column's heading says what the number is.
const STAT_PARTS = {
  value: <span className={styles.statValue} />,
  label: <span className={styles.statLabel} />,
}

// A thread with unread posts opens at the first of them.
function firstUnread(state?: ThreadState): number | undefined {
  return state && !state.isNew && state.unreadCount > 0
    ? (state.lastReadPostNumber ?? 0) + 1
    : undefined
}
