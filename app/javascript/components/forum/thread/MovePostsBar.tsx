import React, { useEffect, useState } from 'react'
import type {
  ForumCategory,
  ForumPost,
  ForumThread,
} from '@/components/forum/types'
import { usePostSelection } from '@/hooks/forum/use-post-selection'
import { formatCount } from '@/utils/forum/format'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { MoveIcon } from '../icons'
import { MovePostsModal } from './MovePostsModal'
import styles from './MovePostsBar.module.css'

/**
 * The bar at the bottom of the screen while a moderator chooses posts to move. It
 * counts them, and its button opens the modal that says where they go. Escape
 * and Cancel stop choosing, and so does leaving the thread.
 */
export function MovePostsBar({
  thread,
  posts,
  categories,
}: {
  thread: ForumThread
  posts: ForumPost[]
  categories: ForumCategory[]
}) {
  const { t } = useAppTranslation('components/forum/thread/MovePostsBar.tsx')
  const { threadId, postIds, stop } = usePostSelection()
  const [isMoving, setIsMoving] = useState(false)
  const isChoosing = threadId === thread.id

  useEffect(() => {
    if (!isChoosing) {
      return
    }
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape' && !isMoving) {
        stop()
      }
    }
    document.addEventListener('keydown', onKey)
    return () => document.removeEventListener('keydown', onKey)
  }, [isChoosing, isMoving, stop])

  // Choosing ends when the page shows another thread.
  useEffect(() => () => stop(), [thread.id, stop])

  if (!isChoosing) {
    return null
  }
  const chosen = posts.filter((post) => postIds.includes(post.id))

  return (
    <>
      <div className={styles.bar} role="region" aria-label={t('region')}>
        <p className={styles.count} role="status">
          {chosen.length === 0
            ? t('choosePosts')
            : t('chosen', {
                count: chosen.length,
                formattedCount: formatCount(chosen.length),
              })}
        </p>
        <button type="button" className="btn-default btn-s" onClick={stop}>
          {t('cancel')}
        </button>
        <button
          type="button"
          className="btn-primary btn-s"
          disabled={chosen.length === 0}
          onClick={() => setIsMoving(true)}
        >
          <MoveIcon className={styles.icon} />
          {t('move')}
        </button>
      </div>
      {isMoving && (
        <MovePostsModal
          thread={thread}
          posts={chosen}
          categories={categories}
          onClose={() => setIsMoving(false)}
        />
      )}
    </>
  )
}
