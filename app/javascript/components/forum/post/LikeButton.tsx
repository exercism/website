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
  const [count, setCount] = useState(post.likes_count)
  const [busy, setBusy] = useState(false)

  // A partial reload brings newer values.
  useEffect(() => {
    setLiked(isLiked)
    setCount(post.likes_count)
  }, [isLiked, post.likes_count])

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
    setCount(count + (liked ? -1 : 1))
    try {
      setCount(liked ? await unlikePost(post.id) : await likePost(post.id))
    } catch (error) {
      setLiked(liked)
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
      className={`${styles.action} ${liked ? styles.liked : ''}`}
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
