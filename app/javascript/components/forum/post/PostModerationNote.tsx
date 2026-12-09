import React from 'react'
import { router } from '@inertiajs/react'
import type { ForumPost, PostModeration } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useViewer } from '@/hooks/forum/use-viewer'
import {
  approveUser,
  decideOnReportedPost,
  deletePost,
  deleteThread,
  disableUser,
} from '@/utils/forum/api'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import styles from './Post.module.css'

const FOR_AUTHOR: Record<PostModeration['state'], string> = {
  awaiting_check:
    'Only you and the moderators can see this post until it has been checked.',
  flagged: 'This post is being checked by moderators',
  author_in_purgatory: 'This post is being checked by moderators',
  author_disabled: 'Others see this post as deleted.',
  // Only moderators get this state, so this shows on a moderator's own post.
  reported: 'This post needs checking',
}

const FOR_MODERATORS: Record<PostModeration['state'], string> = {
  awaiting_check:
    'Only its author and the moderators can see this post until it has been checked.',
  flagged: 'This post needs checking',
  author_in_purgatory: 'This post needs checking',
  author_disabled:
    'Its author is disabled, so others see this post as deleted.',
  reported: 'This post needs checking',
}

// Tells the post's author, or a moderator, why others don't see the post as
// normal. It also tells moderators that someone reported a post that others
// still see as normal. A moderator can approve or delete a flagged or reported
// post here, or a post by an author in purgatory, or disable its author.
//
// The buttons act on the post's open review item. A post by an author in
// purgatory usually has none, because the report put the author in purgatory.
// Then Approve approves the author, as the "Users to check" page does, and
// Delete deletes the post as the post's own Delete does.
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
  const viewer = useViewer()
  const reviewItemId = moderation.reviewItemId
  const handle = post.author?.handle
  const decidesOnAuthor =
    reviewItemId === null &&
    moderation.state === 'author_in_purgatory' &&
    !!viewer?.isModerator &&
    !isAuthor
  const canDecide = reviewItemId !== null || decidesOnAuthor

  // Deleting the opening post deletes the thread, so the thread reloads too.
  const reload = () =>
    router.reload({ only: [...THREAD_POSTS_PROPS, 'thread'] })

  const approve = () => {
    if (decidesOnAuthor) {
      if (!handle) return
      if (
        !window.confirm(
          `Approve ${handle}? They won't be checked again, and everyone will see what they wrote.`
        )
      )
        return

      run(async () => {
        await approveUser(handle)
        reload()
      }, `We couldn't approve ${handle}. Please try again.`)
      return
    }

    decide('approve')
  }

  const reject = () => {
    if (!window.confirm('Delete this post?')) return
    if (decidesOnAuthor) {
      run(async () => {
        await (post.number === 1
          ? deleteThread(post.threadId)
          : deletePost(post.id))
        reload()
      }, "We couldn't delete this post. Please try again.")
      return
    }

    decide('reject')
  }

  const decide = (decision: 'approve' | 'reject') => {
    if (reviewItemId === null) return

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
      {canDecide && (
        <div className={styles.moderationActions}>
          <button
            type="button"
            className={styles.moderationButton}
            disabled={busy}
            onClick={approve}
          >
            Approve
          </button>
          <button
            type="button"
            className={styles.moderationButton}
            disabled={busy}
            onClick={reject}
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
