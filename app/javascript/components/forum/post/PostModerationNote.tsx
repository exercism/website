import React, { useState } from 'react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
import type {
  ForumPost,
  ForumThread,
  PostModeration,
} from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { useViewer } from '@/hooks/forum/use-viewer'
import {
  approvePost,
  approveUser,
  decideOnReportedPost,
  deletePost,
  disableUser,
} from '@/utils/forum/api'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CheckIcon, ShieldIcon, TrashIcon } from '../icons'
import { PostDialog } from '../common/PostDialog'
import { DeletePostModal } from './DeletePostModal'
import deleteStyles from './DeletePostModal.module.css'
import styles from './Post.module.css'

// Tells the post's author, or a moderator, why others don't see the post as
// normal. It also tells moderators that someone reported a post that others
// still see as normal. A moderator can approve or delete a flagged or reported
// post here, a post by an author in purgatory or a post waiting for Jev, or
// disable its author.
//
// The buttons act on the post's open review item. A post by an author in
// purgatory usually has none, because the report put the author in purgatory.
// Then Approve approves the author, as the "Users to check" page does, and
// Delete deletes the post as the post's own Delete does. A post waiting for Jev
// has no review item either. Approve shows it to everyone, as Jev passing it
// would, and Delete deletes it in the same way. Deleting or rejecting
// the opening post deletes the thread only when nobody else has replied, and
// then the browser goes to its category.
export function PostModerationNote({
  post,
  thread,
  moderation,
  isAuthor,
  deletesThread,
}: {
  post: ForumPost
  thread: ForumThread
  moderation: PostModeration
  isAuthor: boolean
  // For the opening post: whether deleting it deletes the thread too
  // (viewerState.deletingOpeningPostDeletesThread).
  deletesThread: boolean
}) {
  const { t } = useAppTranslation(
    'components/forum/post/PostModerationNote.tsx'
  )
  const { busy, run } = useForumWrite()
  // The dialog that asks before a decision.
  const [asking, setAsking] = useState<
    'delete' | 'approveUser' | 'disableUser' | null
  >(null)
  const threadPage = useThreadPageUpdates()
  const viewer = useViewer()
  const reviewItemId = moderation.reviewItemId
  const handle = post.author?.handle
  const decidesOnAuthor =
    reviewItemId === null &&
    moderation.state === 'author_in_purgatory' &&
    !!viewer?.isModerator &&
    !isAuthor
  const decidesOnWaitingPost =
    moderation.state === 'awaiting_check' && !!viewer?.isModerator && !isAuthor
  // These have no review item, so the buttons act on the post or its author.
  const decidesWithoutItem = decidesOnAuthor || decidesOnWaitingPost
  const canDecide = reviewItemId !== null || decidesWithoutItem
  // A post others can't see, or that a moderator has to decide on, is amber,
  // for its author and for moderators. Anything else gets a calm purple note.
  // Flagged, or by an author whose posts are all being checked. Others see it
  // as being checked.
  const isFlagged = ['flagged', 'author_in_purgatory'].includes(
    moderation.state
  )
  const needsAction = [
    'flagged',
    'author_in_purgatory',
    'reported',
    'awaiting_check',
  ].includes(moderation.state)

  const deletesWholeThread = post.number === 1 && deletesThread
  // For the opening post, the dialog says whether the thread stays.
  const deleteDialog =
    post.number !== 1
      ? {
          title: t('deletePost.title'),
          description: t('deletePost.description'),
          button: t('deletePost.button'),
        }
      : deletesWholeThread
      ? {
          title: t('deleteOpeningPostAndThread.title'),
          description: t('deleteOpeningPostAndThread.description'),
          button: t('deleteOpeningPostAndThread.button'),
        }
      : {
          title: t('deleteOpeningPost.title'),
          description: t('deleteOpeningPost.description'),
          button: t('deleteOpeningPost.button'),
        }

  // A decision also changes how many posts the moderators' box says are left
  // to check, which is in the moderation prop.
  const reload = () =>
    router.reload({ only: [...THREAD_POSTS_PROPS, 'thread', 'moderation'] })

  const approve = () => {
    if (decidesOnAuthor) {
      setAsking('approveUser')
      return
    }
    if (decidesOnWaitingPost) {
      run(async () => {
        await approvePost(post.id)
        reload()
      }, t('decideFailed'))
      return
    }

    decide('approve')
  }

  const approveAuthor = () => {
    setAsking(null)
    if (!handle) return

    run(async () => {
      await approveUser(handle)
      reload()
    }, t('approveFailed', { handle }))
  }

  const reject = () => {
    setAsking(null)
    if (decidesWithoutItem) {
      run(async () => {
        const result = await deletePost(post.id)
        threadPage.postDeleted(post.id, result)
        toast.success(
          result.isThreadDeleted ? t('threadDeleted') : t('postDeleted')
        )
      }, t('deleteFailed'))
      return
    }

    decide('reject')
  }

  const decide = (decision: 'approve' | 'reject') => {
    if (reviewItemId === null) return

    run(async () => {
      await decideOnReportedPost(reviewItemId, decision)
      if (decision === 'approve') {
        reload()
        return
      }
      if (deletesWholeThread) {
        threadPage.threadDeleted(thread)
        toast.success(t('threadDeleted'))
      } else {
        reload()
        toast.success(t('postDeleted'))
      }
    }, t('decideFailed'))
  }

  const disableAuthor = () => {
    setAsking(null)
    if (!handle) return

    run(async () => {
      await disableUser(handle, post.id)
      if (deletesWholeThread) {
        threadPage.threadDeleted(thread)
      } else {
        reload()
      }
    }, t('disableFailed', { handle }))
  }

  return (
    <div
      className={`${styles.moderationNote} ${
        needsAction ? styles.needsAction : ''
      }`}
      data-moderation-state={moderation.state}
      data-post-id={post.id}
    >
      <ShieldIcon className={styles.moderationIcon} />
      {isAuthor && isFlagged ? (
        <p className={styles.authorFlagged}>
          <strong>{t('flaggedForAuthor.title')}</strong>
          {t('flaggedForAuthor.body')}
        </p>
      ) : (
        <p>
          {isAuthor
            ? t(`forAuthor.${moderation.state}`)
            : t(`forModerators.${moderation.state}`)}
        </p>
      )}
      {canDecide && (
        <div className={styles.moderationActions}>
          <button
            type="button"
            className={`${styles.moderationButton} ${styles.approveButton}`}
            disabled={busy}
            onClick={approve}
          >
            <CheckIcon />
            {t('approve')}
          </button>
          <button
            type="button"
            className={`${styles.moderationButton} ${styles.dangerButton}`}
            disabled={busy}
            onClick={() => setAsking('delete')}
          >
            <TrashIcon />
            {t('delete')}
          </button>
          {handle && (
            <button
              type="button"
              className={`${styles.moderationButton} ${styles.dangerButton}`}
              disabled={busy}
              onClick={() => setAsking('disableUser')}
            >
              {t('disableUser')}
            </button>
          )}
        </div>
      )}
      {handle && (
        <>
          <PostDialog
            open={asking === 'approveUser'}
            post={post}
            icon={<CheckIcon />}
            tone="purple"
            title={t('approveUserDialog.title', { handle })}
            description={t('approveUserDialog.description')}
            onClose={() => setAsking(null)}
            button={
              <button
                type="button"
                className="btn-primary btn-s"
                onClick={approveAuthor}
              >
                {t('approveUserDialog.button')}
              </button>
            }
          />
          <PostDialog
            open={asking === 'disableUser'}
            post={post}
            icon={<ShieldIcon />}
            tone="red"
            title={t('disableUserDialog.title', { handle })}
            description={t('disableUserDialog.description')}
            onClose={() => setAsking(null)}
            button={
              <button
                type="button"
                className={`btn-s ${deleteStyles.delete}`}
                onClick={disableAuthor}
              >
                {t('disableUserDialog.button')}
              </button>
            }
          />
        </>
      )}
      <DeletePostModal
        open={asking === 'delete'}
        post={post}
        onClose={() => setAsking(null)}
        onDelete={reject}
        title={deleteDialog.title}
        description={deleteDialog.description}
        deleteLabel={deleteDialog.button}
      />
    </div>
  )
}
