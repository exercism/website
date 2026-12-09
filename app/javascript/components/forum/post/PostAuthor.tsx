import React from 'react'
import { AvatarWithFlair } from '@/components/user-identity/UserAvatar'
import { isStaff } from '@/components/forum/common/RoleTag'
import type { ForumUser } from '@/components/forum/types'
import styles from './PostAuthor.module.css'

// A post's author, as the avatar beside the post and the name in its header.
// Users without a public profile have no page to link to.

export function AuthorAvatar({ author }: { author: ForumUser }) {
  // Staff have a tag beside their name in place of the flair.
  const avatar = (
    <AvatarWithFlair
      src={author.avatarUrl}
      flair={isStaff(author) ? null : author.flair}
    />
  )
  if (!author.profileUrl) {
    return <span className={styles.avatar}>{avatar}</span>
  }
  return (
    <a
      href={author.profileUrl}
      className={styles.avatar}
      aria-hidden="true"
      tabIndex={-1}
    >
      {avatar}
    </a>
  )
}

export function AuthorName({ author }: { author: ForumUser }) {
  if (!author.profileUrl) {
    return <span className={styles.handle}>{author.handle}</span>
  }
  return (
    <a href={author.profileUrl} className={styles.handle}>
      {author.handle}
    </a>
  )
}
