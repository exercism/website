import React, { useState } from 'react'
import type { ForumPost, ForumThreadRef } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { deletePost, deleteThread } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { DeletePostModal } from './DeletePostModal'
import { TrashIcon } from '../icons'
import { ActionTip } from '../common/ActionTip'
import styles from './PostActions.module.css'

// Deleting a reply leaves a placeholder in its place. Deleting the opening
// post deletes the thread, and the author goes to its category.
export function DeletePostButton({
  post,
  thread,
}: {
  post: ForumPost
  thread: ForumThreadRef
}) {
  const { t } = useAppTranslation('components/forum/post/DeletePostButton.tsx')
  const [confirming, setConfirming] = useState(false)
  const { busy, run } = useForumWrite()
  const isOpeningPost = post.number === 1
  const threadPage = useThreadPageUpdates()

  const remove = () => {
    setConfirming(false)
    run(async () => {
      if (isOpeningPost) {
        threadPage.threadDeleted((await deleteThread(thread.id)).thread)
      } else {
        threadPage.postDeleted(await deletePost(post.id))
      }
    }, t('deleteFailed'))
  }

  return (
    <>
      <ActionTip label={t('delete')}>
        <button
          type="button"
          className={`${styles.action} ${styles.iconOnly} ${styles.delete}`}
          aria-label={t('delete')}
          onClick={() => setConfirming(true)}
          disabled={busy}
        >
          <TrashIcon className={styles.icon} />
        </button>
      </ActionTip>
      <DeletePostModal
        open={confirming}
        post={post}
        onClose={() => setConfirming(false)}
        onDelete={remove}
        title={isOpeningPost ? t('thread.title') : t('post.title')}
        description={
          isOpeningPost ? t('thread.description') : t('post.description')
        }
        deleteLabel={isOpeningPost ? t('thread.button') : t('post.button')}
      />
    </>
  )
}
