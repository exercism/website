import React, { useState } from 'react'
import type { ForumPost, ForumThreadRef } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { deletePost, deleteThread } from '@/utils/forum/api'
import { markThreadRecentlyDeleted } from '@/hooks/forum/use-recently-deleted'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { DeletePostModal } from './DeletePostModal'
import { TrashIcon } from '../icons'
import { ActionTip } from '../common/ActionTip'
import styles from './PostActions.module.css'
import postStyles from './Post.module.css'

// Deleting a reply is final: it leaves a placeholder in its place, and
// moderators still see it, with a band that says so (DeletedBand). Deleting
// the opening post deletes the thread, and the page shows it as deleted, with
// Undo (thread/ThreadView.tsx).
export function DeletePostButton({
  post,
  thread,
}: {
  post: ForumPost
  thread: ForumThreadRef
}) {
  const { t } = useAppTranslation('components/forum/post/DeletePostButton.tsx')
  const [confirming, setConfirming] = useState(false)
  const { busy, run } = useForumWrite()
  const isOpeningPost = post.number === 1
  const threadPage = useThreadPageUpdates()

  const remove = () => {
    setConfirming(false)
    run(async () => {
      if (isOpeningPost) {
        const { thread: deleted } = await deleteThread(thread.id)
        markThreadRecentlyDeleted(thread.id)
        threadPage.threadDeleted(deleted)
      } else {
        threadPage.postDeleted(await deletePost(post.id))
      }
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
        title={isOpeningPost ? t('thread.title') : t('post.title')}
        description={
          isOpeningPost ? t('thread.description') : t('post.description')
        }
        deleteLabel={isOpeningPost ? t('thread.button') : t('post.button')}
      />
    </>
  )
}

// A band across the top of a deleted post, which only moderators see, in the
// style of the moderation band.
export function DeletedBand({ message }: { message: string }) {
  return (
    <div className={`${postStyles.moderationNote} ${postStyles.deletedBand}`}>
      <TrashIcon className={postStyles.moderationIcon} />
      <p>{message}</p>
    </div>
  )
}

// The opening post's bin, greyed out, for an author whose thread others have
// replied to. Its tooltip says why it can't be deleted.
export function LockedDeleteButton() {
  const { t } = useAppTranslation('components/forum/post/DeletePostButton.tsx')
  return (
    <ActionTip label={t('thread.locked')}>
      <button
        type="button"
        className={`${styles.action} ${styles.iconOnly}`}
        aria-label={t('thread.locked')}
        aria-disabled="true"
      >
        <TrashIcon className={styles.icon} />
      </button>
    </ActionTip>
  )
}
