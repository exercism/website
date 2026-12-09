import React from 'react'
import { router } from '@inertiajs/react'
import type { ForumPost, PostModeration } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { decideOnReportedPost, disableUser } from '@/utils/forum/api'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import styles from './Post.module.css'

const FOR_AUTHOR: Record<PostModeration['state'], string> = {
  awaiting_check:
    'Only you and the moderators can see this post until it has been checked.',
  flagged: 'This post is being checked by moderators',
  author_in_purgatory:
    'Others see your posts as pending moderation until a moderator has checked your account.',
  author_disabled: 'Others see this post as deleted.',
  // Only moderators get this state, so this shows on a moderator's own post.
  reported: 'This post needs checking',
}

const FOR_MODERATORS: Record<PostModeration['state'], string> = {
  awaiting_check:
    'Only its author and the moderators can see this post until it has been checked.',
  flagged: 'This post needs checking',
  author_in_purgatory:
    'Its author is in purgatory, so others see this post as pending moderation.',
  author_disabled:
    'Its author is disabled, so others see this post as deleted.',
  reported: 'This post needs checking',
}

// Tells the post's author, or a moderator, why others don't see the post as
// normal. It also tells moderators that someone reported a post that others
// still see as normal. A moderator can approve or delete a flagged or reported
// post here, or disable its author.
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
  const handle = post.author?.handle

  // Deleting the opening post deletes the thread, so the thread reloads too.
  const reload = () =>
    router.reload({ only: [...THREAD_POSTS_PROPS, 'thread'] })

  const decide = (decision: 'approve' | 'reject') => {
    if (reviewItemId === null) return
    if (decision === 'reject' && !window.confirm('Delete this post?')) return

    run(async () => {
      await decideOnReportedPost(reviewItemId, decision)
      reload()
    }, "We couldn't save that decision. Please try again.")
  }

  const disableAuthor = () => {
    if (!handle) return
    if (
      !window.confirm(
        `Disable ${handle}? They won't be able to sign in, and everything they wrote will be hidden.`
      )
    )
      return

    run(async () => {
      await disableUser(handle)
      reload()
    }, `We couldn't disable ${handle}. Please try again.`)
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
            Delete
          </button>
          {handle && (
            <button
              type="button"
              className={styles.moderationButton}
              disabled={busy}
              onClick={disableAuthor}
            >
              Disable user
            </button>
          )}
        </div>
      )}
    </div>
  )
}
