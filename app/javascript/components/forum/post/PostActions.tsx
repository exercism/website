import React, { useState } from 'react'
import toast from 'react-hot-toast'
import { router } from '@inertiajs/react'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'
import { threadSolutionPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { EditPostModal } from '../composer/EditPostModal'
import { CheckIcon, PencilIcon, ReplyIcon } from '../icons'
import { ReplyLink } from '../thread/ReplyLink'
import { DeletePostButton } from './DeletePostButton'
import { LikeButton } from './LikeButton'
import styles from './PostActions.module.css'

interface PostActionsProps {
  post: ForumPost
  thread: ForumThread
  viewerState: ThreadViewerState | null
}

export function PostActions({ post, thread, viewerState }: PostActionsProps) {
  const [busy, setBusy] = useState(false)
  const [editing, setEditing] = useState(false)

  const isOpeningPost = post.number === 1
  const canEdit = viewerState?.editable_post_ids.includes(post.id) ?? false
  const canDelete = viewerState?.deletable_post_ids.includes(post.id) ?? false
  const canMarkSolution =
    (viewerState?.can_mark_solution ?? false) &&
    !isOpeningPost &&
    !post.is_deleted &&
    !thread.is_deleted
  const canReply = !thread.is_closed && !thread.is_deleted && !post.is_deleted

  const toggleSolution = () => {
    const showError = () => {
      toast.error("We couldn't update the solution. Please try again.")
      return false
    }
    const options = {
      preserveScroll: true,
      only: ['thread', 'posts'],
      onStart: () => setBusy(true),
      onFinish: () => setBusy(false),
      onError: (errors: Record<string, string>) => {
        toast.error(Object.values(errors)[0])
      },
      onHttpException: showError,
      onNetworkError: showError,
    }
    if (post.is_solution) {
      router.delete(threadSolutionPath(thread), options)
    } else {
      router.patch(threadSolutionPath(thread), { post_id: post.id }, options)
    }
  }

  return (
    <div className={styles.actions}>
      {canMarkSolution && (
        <button
          type="button"
          className={`${styles.action} ${
            post.is_solution ? styles.solutionActive : ''
          }`}
          onClick={toggleSolution}
          disabled={busy}
        >
          <CheckIcon className={styles.icon} />
          {post.is_solution ? 'Unmark solution' : 'Mark as solution'}
        </button>
      )}
      {canEdit && (
        <>
          <button
            type="button"
            className={styles.action}
            onClick={() => setEditing(true)}
          >
            <PencilIcon className={styles.icon} />
            Edit
          </button>
          <EditPostModal
            post={post}
            thread={thread}
            open={editing}
            onClose={() => setEditing(false)}
          />
        </>
      )}
      {canDelete && <DeletePostButton post={post} thread={thread} />}
      <LikeButton
        post={post}
        isLiked={viewerState?.liked_post_ids.includes(post.id) ?? false}
      />
      {canReply && (
        <ReplyLink
          target={{
            thread: { id: thread.id, slug: thread.slug, title: thread.title },
            replyTo: isOpeningPost
              ? undefined
              : {
                  id: post.id,
                  number: post.number,
                  handle: userOrDeleted(post.author).handle,
                },
          }}
          className={styles.action}
        >
          <ReplyIcon className={styles.icon} />
          Reply
        </ReplyLink>
      )}
    </div>
  )
}
