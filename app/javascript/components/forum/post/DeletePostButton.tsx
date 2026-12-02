import React, { useState } from 'react'
import toast from 'react-hot-toast'
import { router } from '@inertiajs/react'
import { ConfirmationModal } from '@/components/settings/github-syncer/common/ConfirmationModal'
import type { ForumPost, ForumThreadRef } from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { deleteThreadPath, postPath } from '@/utils/forum/urls'
import { TrashIcon } from '../icons'
import styles from './PostActions.module.css'

// Deleting a reply leaves a placeholder in its place. Deleting the opening
// post deletes the thread, and the server sends the author to its category.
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

  const remove = () => {
    setConfirming(false)
    const showError = () => {
      toast.error("We couldn't delete that. Please try again.")
      return false
    }
    const options = {
      onStart: () => setBusy(true),
      onFinish: () => setBusy(false),
      onError: (errors: Record<string, string>) => {
        toast.error(Object.values(errors)[0])
      },
      onHttpException: showError,
      onNetworkError: showError,
    }
    if (isOpeningPost) {
      router.delete(deleteThreadPath(thread), options)
    } else {
      router.delete(postPath(post), {
        ...options,
        preserveScroll: true,
        only: [...THREAD_POSTS_PROPS, 'thread'],
      })
    }
  }

  return (
    <>
      <button
        type="button"
        className={styles.action}
        onClick={() => setConfirming(true)}
        disabled={busy}
      >
        <TrashIcon className={styles.icon} />
        Delete
      </button>
      <ConfirmationModal
        open={confirming}
        onClose={() => setConfirming(false)}
        onConfirm={remove}
        title={isOpeningPost ? 'Delete this thread?' : 'Delete this post?'}
        description={
          isOpeningPost
            ? "Deleting the opening post deletes the whole thread. You can't undo this."
            : "It will show as deleted by its author. You can't undo this."
        }
        confirmLabel={isOpeningPost ? 'Delete thread' : 'Delete post'}
        confirmButtonClass="btn-alert"
      />
    </>
  )
}
