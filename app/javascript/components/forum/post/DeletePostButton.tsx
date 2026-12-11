import React, { useState } from 'react'
import toast from 'react-hot-toast'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { deletePost } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { DeletePostModal } from './DeletePostModal'
import { TrashIcon } from '../icons'
import { ActionTip } from '../common/ActionTip'
import styles from './PostActions.module.css'

// Deleting a reply removes it from the page. Deleting the opening post deletes
// the thread and goes to its category, unless someone else has replied: then
// the post shows as deleted, and the replies stay. The server decides, so the
// page follows what comes back. A toast confirms the deletion, as there is
// nothing left to see.
//
// A moderator deleting someone else's opening post is asked about the post.
// Delete thread in ModeratorControls is how they delete a whole thread.
export function DeletePostButton({
  post,
  thread,
  deletesThread,
  isOwnPost,
}: {
  post: ForumPost
  thread: ForumThread
  isOwnPost: boolean
  // For the opening post: whether deleting it deletes the thread too
  // (viewerState.deletingOpeningPostDeletesThread).
  deletesThread: boolean
}) {
  const { t } = useAppTranslation('components/forum/post/DeletePostButton.tsx')
  const [confirming, setConfirming] = useState(false)
  const { busy, run } = useForumWrite()
  const threadPage = useThreadPageUpdates()
  const confirmation = {
    reply: {
      title: t('reply.title'),
      description: t('reply.description'),
      button: t('reply.button'),
    },
    openingPost: {
      title: t('openingPost.title'),
      description: t('openingPost.description'),
      button: t('openingPost.button'),
    },
    thread: {
      title: t('thread.title'),
      description: t('thread.description'),
      button: t('thread.button'),
    },
    threadWithReplies: {
      title: t('threadWithReplies.title'),
      description: t('threadWithReplies.description'),
      button: t('threadWithReplies.button'),
    },
    othersOpeningPost: {
      title: t('othersOpeningPost.title'),
      description: t('othersOpeningPost.description'),
      button: t('othersOpeningPost.button'),
    },
    othersOpeningPostDeletesThread: {
      title: t('othersOpeningPostDeletesThread.title'),
      description: t('othersOpeningPostDeletesThread.description'),
      button: t('othersOpeningPostDeletesThread.button'),
    },
  }[deletionKind(post, thread, deletesThread, isOwnPost)]

  const remove = () => {
    setConfirming(false)
    run(async () => {
      const result = await deletePost(post.id)
      threadPage.postDeleted(post.id, result)
      toast.success(
        result.isThreadDeleted ? t('threadDeleted') : t('postDeleted')
      )
    }, t('deleteFailed'))
  }

  return (
    <>
      <ActionTip label={t('delete')}>
        <button
          type="button"
          className={`${styles.action} ${styles.iconOnly} ${styles.delete}`}
          aria-label={t('delete')}
          onClick={() => setConfirming(true)}
          disabled={busy}
        >
          <TrashIcon className={styles.icon} />
        </button>
      </ActionTip>
      <DeletePostModal
        open={confirming}
        post={post}
        onClose={() => setConfirming(false)}
        onDelete={remove}
        title={confirmation.title}
        description={confirmation.description}
        deleteLabel={confirmation.button}
      />
    </>
  )
}

// What deleting the post will do, to say so before it happens.
function deletionKind(
  post: ForumPost,
  thread: ForumThread,
  deletesThread: boolean,
  isOwnPost: boolean
):
  | 'reply'
  | 'openingPost'
  | 'thread'
  | 'threadWithReplies'
  | 'othersOpeningPost'
  | 'othersOpeningPostDeletesThread' {
  if (post.number !== 1) {
    return 'reply'
  }
  if (!isOwnPost) {
    return deletesThread
      ? 'othersOpeningPostDeletesThread'
      : 'othersOpeningPost'
  }
  if (!deletesThread) {
    return 'openingPost'
  }
  return thread.postsCount > 1 ? 'threadWithReplies' : 'thread'
}
