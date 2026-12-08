import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { HandleWithFlair } from '@/components/common/HandleWithFlair'
import { isStaff } from '@/components/forum/common/RoleTag'
import type { ForumUser } from '@/components/forum/types'
import styles from './PostAuthor.module.css'

// A post's author, as the avatar beside the post and the name in its header.
// Users without a public profile have no page to link to.

export function AuthorAvatar({ author }: { author: ForumUser }) {
  const avatar = <Avatar src={author.avatarUrl} />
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
    return (
      <span className={styles.handle}>
        <AuthorHandle author={author} />
      </span>
    )
  }
  return (
    <a href={author.profileUrl} className={styles.handle}>
      <AuthorHandle author={author} />
    </a>
  )
}

function AuthorHandle({ author }: { author: ForumUser }) {
  // Staff have a tag beside their name in place of the icon.
  if (!author.flair || isStaff(author)) {
    return <>{author.handle}</>
  }
  return (
    <HandleWithFlair handle={author.handle} flair={author.flair} size="small" />
  )
}
