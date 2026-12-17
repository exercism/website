import React, { type ReactNode } from 'react'
import { Avatar } from '@/components/common/Avatar'
import { Modal } from '@/components/modals/Modal'
import type { ForumPost } from '@/components/forum/types'
import { excerptFromHtml } from '@/utils/forum/excerpt'
import { userOrDeleted } from '@/utils/forum/users'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import theme from '../layout/ForumTheme.module.css'
import { RelativeTime } from './RelativeTime'
import styles from './PostDialog.module.css'

interface PostDialogProps {
  open: boolean
  // The post it is about, whose first lines are shown. A dialog about a whole
  // thread has none.
  post?: ForumPost
  icon: ReactNode
  tone: 'red' | 'amber' | 'purple'
  title: string
  description: string
  // Between the post and the buttons.
  children?: ReactNode
  // Cancel comes before it.
  button: ReactNode
  // In place of the forum's own Cancel, for a page with its own copy.
  cancelLabel?: string
  onClose: () => void
  // Whether it shows the post's first lines. The flag dialog doesn't.
  showPost?: boolean
  // The small line above the title, such as the handle of a user, for a
  // dialog that isn't about a post.
  eyebrow?: string
  // Runs once the dialog is open, such as to move the focus from Cancel to a field.
  onAfterOpen?: () => void
}

// The site's confirmation dialog, in the forum's style: about one post, for
// deleting it or flagging it, or about anything else, such as a thread, a
// message or a user. It shows the post's first lines unless the post is a
// placeholder. Its styles carry the forum's colours with them, so it looks
// the same on any page. Cancel has the focus
// when it opens, so a stray Enter does nothing.
export function PostDialog({
  open,
  post,
  icon,
  tone,
  title,
  description,
  children,
  button,
  cancelLabel,
  onClose,
  showPost = true,
  eyebrow,
  onAfterOpen,
}: PostDialogProps) {
  const { t } = useAppTranslation('components/forum/common/PostDialog.tsx')
  const shown =
    showPost && post && !post.isDeleted && !post.isBeingChecked ? post : null

  return (
    <Modal
      open={open}
      onClose={onClose}
      onAfterOpen={onAfterOpen}
      className={styles.overlay}
      ReactModalClassName={`${styles.modal} ${theme.theme}`}
      aria={{
        labelledby: 'post-dialog-title',
        describedby: 'post-dialog-description',
      }}
    >
      <header className={styles.header}>
        <span className={`${styles.icon} ${styles[tone]}`}>{icon}</span>
        <div className={styles.titles}>
          {(post || eyebrow) && (
            <p className={styles.eyebrow}>
              {post ? t('postInThread', { number: post.number }) : eyebrow}
            </p>
          )}
          <h3 id="post-dialog-title" className={styles.title}>
            {title}
          </h3>
        </div>
      </header>
      <p id="post-dialog-description" className={styles.description}>
        {description}
      </p>
      {shown && (
        <div className={styles.post}>
          <Avatar
            src={userOrDeleted(shown.author).avatarUrl}
            className={styles.avatar}
          />
          <div className={styles.postText}>
            <strong>{userOrDeleted(shown.author).handle}</strong>
            <RelativeTime iso={shown.createdAt} />
            <p>{excerptFromHtml(shown.contentHtml)}</p>
          </div>
        </div>
      )}
      {children}
      <div className={styles.buttons}>
        <button
          type="button"
          className="btn-default btn-s"
          autoFocus
          onClick={onClose}
        >
          {cancelLabel ?? t('cancel')}
        </button>
        {button}
      </div>
    </Modal>
  )
}
