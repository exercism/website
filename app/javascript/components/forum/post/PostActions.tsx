import React, { useState } from 'react'
import toast from 'react-hot-toast'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import {
  ForumRequestError,
  markResolution,
  unmarkResolution,
} from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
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
  const threadPage = useThreadPageUpdates()

  const isOpeningPost = post.number === 1
  const canEdit = viewerState?.editable_post_ids.includes(post.id) ?? false
  const canDelete = viewerState?.deletable_post_ids.includes(post.id) ?? false
  const canMarkResolution =
    (viewerState?.can_mark_resolution ?? false) &&
    !isOpeningPost &&
    !post.is_deleted &&
    !thread.is_deleted
  const canReply = !thread.is_closed && !thread.is_deleted && !post.is_deleted

  const toggleResolution = async () => {
    setBusy(true)
    try {
      threadPage.resolutionChanged(
        post.is_resolution
          ? await unmarkResolution(thread.id)
          : await markResolution(thread.id, post.id)
      )
    } catch (error) {
      if (error instanceof ForumRequestError) {
        toast.error(error.message)
      } else {
        reportError(error)
        toast.error("We couldn't update the resolution. Please try again.")
      }
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className={styles.actions}>
      {canMarkResolution && (
        <button
          type="button"
          className={`${styles.action} ${
            post.is_resolution ? styles.resolutionActive : ''
          }`}
          onClick={toggleResolution}
          disabled={busy}
        >
          <CheckIcon className={styles.icon} />
          {post.is_resolution ? 'Unmark resolution' : 'Mark as resolution'}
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
