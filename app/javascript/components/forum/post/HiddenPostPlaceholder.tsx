import React from 'react'
import type { ForumPost } from '@/components/forum/types'
// The placeholder's rules replace some of the card's, so its module comes
// after Post.module.css.
import postStyles from './Post.module.css'
import styles from './HiddenPostPlaceholder.module.css'

// A hidden reply keeps its place, so post numbers and links to it still work. It
// says nothing about who wrote it.
export function HiddenPostPlaceholder({ post }: { post: ForumPost }) {
  return (
    <article
      id={`post-${post.number}`}
      className={`${postStyles.post} ${styles.placeholder}`}
      data-post-number={post.number}
      data-post-id={post.id}
    >
      <span className={styles.avatar} aria-hidden="true" />
      <p className={styles.placeholderText}>{hiddenPostText(post)}</p>
    </article>
  )
}

function hiddenPostText(post: ForumPost): string {
  if (post.isFlagged) return 'This is a post being checked'
  if (post.isBeingChecked) return 'This post is pending moderation'

  return 'This post was deleted by its author'
}
