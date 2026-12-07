import React, { useEffect, useState } from 'react'
import toast from 'react-hot-toast'
import type { ForumPost } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { likePost, unlikePost } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { goToSignIn } from '@/utils/forum/sign-in'
import { HeartIcon } from '../icons'
import styles from './PostActions.module.css'

// The server refuses likes on your own posts, so those show only the count.
export function LikeButton({
  post,
  isLiked,
}: {
  post: ForumPost
  isLiked: boolean
}) {
  const viewer = useViewer()
  const [liked, setLiked] = useState(isLiked)
  const [count, setCount] = useState(post.likesCount)
  const [busy, setBusy] = useState(false)
  // Plays the heart's animation. Only a click sets it, so a post that was
  // already liked doesn't animate when the page loads.
  const [justLiked, setJustLiked] = useState(false)

  // A partial reload brings newer values.
  useEffect(() => {
    setLiked(isLiked)
    setCount(post.likesCount)
  }, [isLiked, post.likesCount])

  if (
    viewer &&
    post.author?.handle.toLowerCase() === viewer.handle.toLowerCase()
  ) {
    return (
      <span className={styles.likeCount} aria-label={likesLabel(count)}>
        <HeartIcon className={styles.icon} />
        {count > 0 && <span aria-hidden="true">{count}</span>}
      </span>
    )
  }

  const toggleLike = async () => {
    if (!viewer) {
      goToSignIn()
      return
    }
    if (busy) {
      return
    }
    setBusy(true)
    setLiked(!liked)
    setJustLiked(!liked)
    setCount(count + (liked ? -1 : 1))
    try {
      setCount(liked ? await unlikePost(post.id) : await likePost(post.id))
    } catch (error) {
      setLiked(liked)
      setJustLiked(false)
      setCount(count)
      reportError(error)
      toast.error("We couldn't save your like. Please try again.")
    } finally {
      setBusy(false)
    }
  }

  return (
    <button
      type="button"
      className={`${styles.action} ${styles.like} ${
        liked ? styles.liked : ''
      } ${justLiked ? styles.justLiked : ''}`}
      onClick={toggleLike}
      aria-pressed={liked}
      aria-label={liked ? 'Unlike this post' : 'Like this post'}
    >
      <HeartIcon className={styles.icon} />
      {count > 0 && <span>{count}</span>}
    </button>
  )
}

function likesLabel(count: number): string {
  return count === 1 ? '1 like' : `${count} likes`
}
