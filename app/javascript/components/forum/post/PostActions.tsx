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
import { PencilIcon, ReplyIcon, SquareTickIcon } from '../icons'
import { ReplyLink } from '../thread/ReplyLink'
import { CopyLinkButton } from './CopyLinkButton'
import { DeletePostButton } from './DeletePostButton'
import { FlagButton } from './FlagButton'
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
  const canEdit = viewerState?.editablePostIds.includes(post.id) ?? false
  const canDelete = viewerState?.deletablePostIds.includes(post.id) ?? false
  const canMarkResolution =
    (viewerState?.canMarkResolution ?? false) &&
    !isOpeningPost &&
    !post.isDeleted &&
    !thread.isDeleted
  const canReply =
    (viewerState?.canReply ?? (!thread.isClosed && !thread.isDeleted)) &&
    !post.isDeleted

  const answerLabel = post.isResolution
    ? 'Unmark as the answer'
    : 'Mark as the answer'

  const toggleResolution = async () => {
    setBusy(true)
    try {
      threadPage.resolutionChanged(
        post.isResolution
          ? await unmarkResolution(thread.id)
          : await markResolution(thread.id, post.id)
      )
    } catch (error) {
      if (error instanceof ForumRequestError) {
        toast.error(error.message)
      } else {
        reportError(error)
        toast.error("We couldn't update the answer. Please try again.")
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
          className={`${styles.action} ${styles.iconOnly} ${styles.answer} ${
            post.isResolution ? styles.answerActive : ''
          }`}
          title={answerLabel}
          aria-label={answerLabel}
          onClick={toggleResolution}
          disabled={busy}
        >
          <SquareTickIcon className={styles.answerIcon} />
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
        isLiked={viewerState?.likedPostIds.includes(post.id) ?? false}
      />
      {!post.isDeleted && (
        <>
          <FlagButton />
          <CopyLinkButton post={post} thread={thread} />
        </>
      )}
      {canReply && (
        <ReplyLink
          target={{
            thread: {
              id: thread.id,
              slug: thread.slug,
              title: thread.title,
              author: thread.author,
            },
            replyTo: isOpeningPost
              ? undefined
              : {
                  id: post.id,
                  number: post.number,
                  handle: userOrDeleted(post.author).handle,
                },
          }}
          className={`${styles.action} ${styles.reply}`}
        >
          <ReplyIcon className={styles.icon} />
          Reply
        </ReplyLink>
      )}
    </div>
  )
}
