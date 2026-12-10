import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { Modal } from '@/components/modals/Modal'
import type { ForumThread } from '@/components/forum/types'
import { userOrDeleted } from '@/utils/forum/users'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import theme from '../layout/ForumTheme.module.css'
import { UndoIcon } from '../icons'
// The forum's dialog about a post (common/PostDialog.tsx), about a thread.
import dialog from '../common/PostDialog.module.css'
import styles from './RestoreThreadModal.module.css'

// Asks a moderator before a deleted thread is restored, and shows which one.
// Cancel has the focus when it opens, so a stray Enter does nothing.
export function RestoreThreadModal({
  open,
  thread,
  onRestore,
  onClose,
}: {
  open: boolean
  thread: ForumThread
  onRestore: () => void
  onClose: () => void
}) {
  const { t } = useAppTranslation(
    'components/forum/thread/RestoreThreadModal.tsx'
  )
  const author = userOrDeleted(thread.author)
  // Every post apart from the opening one.
  const replies = Math.max(thread.postsCount - 1, 0)

  return (
    <Modal
      open={open}
      onClose={onClose}
      className={dialog.overlay}
      ReactModalClassName={`${dialog.modal} ${theme.theme}`}
      aria={{
        labelledby: 'restore-thread-title',
        describedby: 'restore-thread-description',
      }}
    >
      <header className={dialog.header}>
        <span className={`${dialog.icon} ${dialog.purple}`}>
          <UndoIcon />
        </span>
        <div className={dialog.titles}>
          <p className={dialog.eyebrow}>{t('eyebrow')}</p>
          <h3 id="restore-thread-title" className={dialog.title}>
            {t('title')}
          </h3>
        </div>
      </header>
      <p id="restore-thread-description" className={dialog.description}>
        {t('description')}
      </p>
      <div className={dialog.post}>
        <Avatar src={author.avatarUrl} className={dialog.avatar} />
        <div className={dialog.postText}>
          {/* The name, with how many replies the thread has at the end. */}
          <div className={styles.top}>
            <strong>{author.handle}</strong>
            <span className={styles.count}>
              {replies === 0
                ? t('noReplies')
                : t('replies', { count: replies })}
            </span>
          </div>
          <p>{thread.title}</p>
        </div>
      </div>
      <div className={dialog.buttons}>
        <button
          type="button"
          className="btn-default btn-s"
          autoFocus
          onClick={onClose}
        >
          {t('cancel')}
        </button>
        <button type="button" className="btn-primary btn-s" onClick={onRestore}>
          {t('restore')}
        </button>
      </div>
    </Modal>
  )
}
