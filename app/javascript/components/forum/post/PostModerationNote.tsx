import React from 'react'
import { router } from '@inertiajs/react'
import type { ForumPost, PostModeration } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { decideOnFlaggedPost } from '@/utils/forum/api'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import styles from './Post.module.css'

const FOR_AUTHOR: Record<PostModeration['state'], string> = {
  awaiting_check:
    'Only you and the moderators can see this post until it has been checked.',
  flagged:
    'This post was flagged. Others see it as pending moderation until a moderator has checked it.',
  author_in_purgatory:
    'Others see your posts as pending moderation until a moderator has checked your account.',
  author_disabled: 'Others see this post as deleted.',
}

const FOR_MODERATORS: Record<PostModeration['state'], string> = {
  awaiting_check:
    'Only its author and the moderators can see this post until it has been checked.',
  flagged:
    'This post was flagged. Others see it as pending moderation until a moderator approves or rejects it.',
  author_in_purgatory:
    'Its author is in purgatory, so others see this post as pending moderation.',
  author_disabled:
    'Its author is disabled, so others see this post as deleted.',
}

// Tells the post's author, or a moderator, why others don't see the post as
// normal. A moderator can approve or reject a flagged post here.
export function PostModerationNote({
  post,
  moderation,
  isAuthor,
}: {
  post: ForumPost
  moderation: PostModeration
  isAuthor: boolean
}) {
  const { busy, run } = useForumWrite()
  const reviewItemId = moderation.reviewItemId

  const decide = (decision: 'approve' | 'reject') => {
    if (reviewItemId === null) return

    run(async () => {
      await decideOnFlaggedPost(reviewItemId, decision)
      // Rejecting the opening post deletes the thread.
      router.reload({ only: [...THREAD_POSTS_PROPS, 'thread'] })
    }, "We couldn't save that decision. Please try again.")
  }

  return (
    <div
      className={styles.moderationNote}
      data-moderation-state={moderation.state}
      data-post-id={post.id}
    >
      <p>
        {isAuthor
          ? FOR_AUTHOR[moderation.state]
          : FOR_MODERATORS[moderation.state]}
      </p>
      {reviewItemId !== null && (
        <div className={styles.moderationActions}>
          <button
            type="button"
            className={styles.moderationButton}
            disabled={busy}
            onClick={() => decide('approve')}
          >
            Approve
          </button>
          <button
            type="button"
            className={styles.moderationButton}
            disabled={busy}
            onClick={() => decide('reject')}
          >
            Reject
          </button>
        </div>
      )}
    </div>
  )
}
