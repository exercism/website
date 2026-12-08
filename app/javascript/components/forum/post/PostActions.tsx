import React, { useState } from 'react'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'
import { useAnswerToggle } from '@/hooks/forum/use-answer-toggle'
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
  const [editing, setEditing] = useState(false)
  const { busy, toggle } = useAnswerToggle(post, thread)

  const isOpeningPost = post.number === 1
  const canEdit = viewerState?.editablePostIds.includes(post.id) ?? false
  const canDelete = viewerState?.deletablePostIds.includes(post.id) ?? false
  const canMarkResolution =
    (viewerState?.canMarkResolution ?? false) &&
    !isOpeningPost &&
    // The answer's own tag unmarks it.
    !post.isResolution &&
    !post.isDeleted &&
    !thread.isDeleted
  const canReply =
    (viewerState?.canReply ?? (!thread.isClosed && !thread.isDeleted)) &&
    !post.isDeleted

  return (
    <div className={styles.actions}>
      {canMarkResolution && (
        <button
          type="button"
          className={`${styles.action} ${styles.iconOnly} ${styles.answer}`}
          title="Mark as the answer"
          aria-label="Mark as the answer"
          onClick={toggle}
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
      {!post.isDeleted && (
        <>
          <FlagButton />
          <CopyLinkButton post={post} thread={thread} />
        </>
      )}
      <LikeButton
        post={post}
        isLiked={viewerState?.likedPostIds.includes(post.id) ?? false}
      />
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
