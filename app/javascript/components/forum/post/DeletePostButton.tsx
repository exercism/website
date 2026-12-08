import React, { useState } from 'react'
import toast from 'react-hot-toast'
import type { ForumPost, ForumThreadRef } from '@/components/forum/types'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { deletePost, deleteThread, ForumRequestError } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { DeleteModal } from '../common/DeleteModal'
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
  const [confirming, setConfirming] = useState(false)
  const [busy, setBusy] = useState(false)
  const isOpeningPost = post.number === 1
  const threadPage = useThreadPageUpdates()

  const remove = async () => {
    setConfirming(false)
    setBusy(true)
    try {
      if (isOpeningPost) {
        threadPage.threadDeleted((await deleteThread(thread.id)).thread)
      } else {
        threadPage.postDeleted(await deletePost(post.id))
      }
    } catch (error) {
      if (error instanceof ForumRequestError) {
        toast.error(error.message)
      } else {
        reportError(error)
        toast.error("We couldn't delete that. Please try again.")
      }
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      <ActionTip label="Delete">
        <button
          type="button"
          className={`${styles.action} ${styles.iconOnly} ${styles.delete}`}
          aria-label="Delete"
          onClick={() => setConfirming(true)}
          disabled={busy}
        >
          <TrashIcon className={styles.icon} />
        </button>
      </ActionTip>
      <DeleteModal
        open={confirming}
        post={post}
        onClose={() => setConfirming(false)}
        onDelete={remove}
        title={isOpeningPost ? 'Delete this thread?' : 'Delete this post?'}
        description={
          isOpeningPost
            ? "Deleting the opening post deletes the whole thread. You can't undo this."
            : "It will show as deleted by its author. You can't undo this."
        }
        deleteLabel={isOpeningPost ? 'Delete thread' : 'Delete post'}
      />
    </>
  )
}
