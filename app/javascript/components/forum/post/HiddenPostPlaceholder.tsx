import React from 'react'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { useViewer } from '@/hooks/forum/use-viewer'
import { ShieldIcon, TrashIcon } from '../icons'
import { DeleteThreadButton } from '../thread/DeleteThreadButton'
// The placeholder's rules replace some of the card's, so its module comes
// after Post.module.css.
import postStyles from './Post.module.css'
import actions from './PostActions.module.css'
import styles from './HiddenPostPlaceholder.module.css'

// A post being checked keeps its place, so links to it still work, and so does
// a deleted opening post, so the thread still has a start. It says nothing
// about who wrote it.
export function HiddenPostPlaceholder({
  post,
  thread,
  viewerState,
}: {
  post: ForumPost
  thread: ForumThread
  viewerState: ThreadViewerState | null
}) {
  const { t } = useAppTranslation(
    'components/forum/post/HiddenPostPlaceholder.tsx'
  )
  const viewer = useViewer()
  return (
    <article
      id={`post-${post.number}`}
      className={`${postStyles.post} ${styles.placeholder}`}
      tabIndex={-1}
      data-shortcut-item
      data-post-number={post.number}
      data-post-id={post.id}
    >
      {/* A grey icon where the avatar would be: a shield while it is being
          checked, and a bin once it is deleted. */}
      <span className={styles.avatar} aria-hidden="true">
        {post.isBeingChecked ? <ShieldIcon /> : <TrashIcon />}
      </span>
      <div className={styles.row}>
        <p className={styles.placeholderText}>
          {post.isBeingChecked ? (
            <>
              <strong>{t('beingCheckedTitle')}</strong>
              {t('beingChecked')}
            </>
          ) : (
            <strong>{t('deleted')}</strong>
          )}
        </p>
        {/* A deleted opening post has no Delete, so its author can delete
            the thread here once every reply left is their own. Moderators
            have Delete thread in their box. */}
        {post.number === 1 &&
          post.isDeleted &&
          !viewer?.isModerator &&
          viewerState?.canDeleteThread && (
            <DeleteThreadButton
              thread={thread}
              className={`${actions.action} ${actions.delete}`}
            >
              <TrashIcon className={actions.icon} />
              {t('deleteThread')}
            </DeleteThreadButton>
          )}
      </div>
    </article>
  )
}
