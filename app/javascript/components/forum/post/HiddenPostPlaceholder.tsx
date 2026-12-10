import React from 'react'
import type { ForumPost } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ShieldIcon, TrashIcon } from '../icons'
import { UndoDeleteBand } from './DeletePostButton'
// The placeholder's rules replace some of the card's, so its module comes
// after Post.module.css.
import postStyles from './Post.module.css'
import styles from './HiddenPostPlaceholder.module.css'

// A hidden reply keeps its place, so post numbers and links to it still work. It
// says nothing about who wrote it.
export function HiddenPostPlaceholder({ post }: { post: ForumPost }) {
  const { t } = useAppTranslation(
    'components/forum/post/HiddenPostPlaceholder.tsx'
  )
  return (
    <article
      id={`post-${post.number}`}
      className={`${postStyles.post} ${styles.placeholder}`}
      data-post-number={post.number}
      data-post-id={post.id}
    >
      <UndoDeleteBand post={post} />
      {/* A grey icon where the avatar would be: a shield while it is being
          checked, and a bin once it is deleted. */}
      <span className={styles.avatar} aria-hidden="true">
        {post.isBeingChecked ? <ShieldIcon /> : <TrashIcon />}
      </span>
      <p className={styles.placeholderText}>
        {post.isBeingChecked ? t('beingChecked') : t('deletedByAuthor')}
      </p>
    </article>
  )
}
