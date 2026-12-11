import React, { useEffect, useState } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { useViewer } from '@/hooks/forum/use-viewer'
import { likePost, unlikePost } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { HeartIcon } from '../icons'
import styles from './PostActions.module.css'

// The server refuses likes on your own posts, and on every post in a deleted
// thread (countOnly), so those show only the count. So do signed-out visitors.
export function LikeButton({
  post,
  isLiked,
  countOnly = false,
}: {
  post: ForumPost
  isLiked: boolean
  countOnly?: boolean
}) {
  const { t } = useAppTranslation('components/forum/post/LikeButton.tsx')
  const viewer = useViewer()
  const threadPage = useThreadPageUpdates()
  const [liked, setLiked] = useState(isLiked)
  const [count, setCount] = useState(post.likesCount)
  const { run } = useForumWrite()
  // Plays the heart's animation. Only a click sets it, so a post that was
  // already liked doesn't animate when the page loads.
  const [justLiked, setJustLiked] = useState(false)

  // A partial reload brings newer values.
  useEffect(() => {
    setLiked(isLiked)
    setCount(post.likesCount)
  }, [isLiked, post.likesCount])

  // A signed-out visitor can't like, so they see the count only, and nothing
  // when there are no likes.
  if (!viewer && count === 0) {
    return null
  }

  if (
    countOnly ||
    !viewer ||
    post.author?.handle.toLowerCase() === viewer.handle.toLowerCase()
  ) {
    return (
      <span className={styles.likeCount} aria-label={t('likes', { count })}>
        <HeartIcon className={styles.icon} />
        {count > 0 && <span aria-hidden="true">{count}</span>}
      </span>
    )
  }

  // Here, and on the rest of the page, which has the thread's total.
  const show = (nextLiked: boolean, nextCount: number) => {
    setLiked(nextLiked)
    setCount(nextCount)
    threadPage.likeChanged(post, nextLiked, nextCount)
  }

  const toggleLike = async () => {
    await run(async () => {
      setJustLiked(!liked)
      show(!liked, count + (liked ? -1 : 1))
      try {
        show(
          !liked,
          liked ? await unlikePost(post.id) : await likePost(post.id)
        )
      } catch (error) {
        setJustLiked(false)
        show(liked, count)
        throw error
      }
    }, t('saveFailed'))
  }

  return (
    <button
      type="button"
      className={`${styles.action} ${styles.like} ${
        liked ? styles.liked : ''
      } ${justLiked ? styles.justLiked : ''}`}
      onClick={toggleLike}
      aria-pressed={liked}
      aria-label={liked ? t('unlikeThisPost') : t('likeThisPost')}
    >
      <HeartIcon className={styles.icon} />
      {count > 0 && <span>{count}</span>}
    </button>
  )
}
