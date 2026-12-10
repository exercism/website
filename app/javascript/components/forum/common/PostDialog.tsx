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
  // The post it is about, whose first lines are shown.
  post: ForumPost
  icon: ReactNode
  tone: 'red' | 'amber'
  title: string
  description: string
  // Between the post and the buttons.
  children?: ReactNode
  // Cancel comes before it.
  button: ReactNode
  onClose: () => void
  // Whether it shows the post's first lines. The flag dialog doesn't.
  showPost?: boolean
}

// A dialog about one post, for deleting it or flagging it. Cancel has the focus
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
  onClose,
  showPost = true,
}: PostDialogProps) {
  const { t } = useAppTranslation('components/forum/common/PostDialog.tsx')
  const author = userOrDeleted(post.author)

  return (
    <Modal
      open={open}
      onClose={onClose}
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
          <p className={styles.eyebrow}>
            {t('postInThread', { number: post.number })}
          </p>
          <h3 id="post-dialog-title" className={styles.title}>
            {title}
          </h3>
        </div>
      </header>
      <p id="post-dialog-description" className={styles.description}>
        {description}
      </p>
      {showPost && (
        <div className={styles.post}>
          <Avatar src={author.avatarUrl} className={styles.avatar} />
          <div className={styles.postText}>
            <strong>{author.handle}</strong>
            <RelativeTime iso={post.createdAt} />
            <p>{excerptFromHtml(post.contentHtml)}</p>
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
          {t('cancel')}
        </button>
        {button}
      </div>
    </Modal>
  )
}
