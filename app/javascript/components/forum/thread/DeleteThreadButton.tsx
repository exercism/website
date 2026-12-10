import React, { useState, type ReactNode } from 'react'
import toast from 'react-hot-toast'
import type { ForumThread } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { deleteThread } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PostDialog } from '../common/PostDialog'
import { TrashLinesIcon } from '../icons'
import modalStyles from '../post/DeletePostModal.module.css'

// Deletes the whole thread, after asking, and then goes to its category. The
// moderators' box has one, and so does a deleted opening post for its author.
export function DeleteThreadButton({
  thread,
  className,
  children,
}: {
  thread: ForumThread
  className: string
  children: ReactNode
}) {
  const { t } = useAppTranslation(
    'components/forum/thread/DeleteThreadButton.tsx'
  )
  const [confirming, setConfirming] = useState(false)
  const { busy, run } = useForumWrite()
  const threadPage = useThreadPageUpdates()
  const hasReplies = thread.postsCount > 1

  const remove = () => {
    setConfirming(false)
    run(async () => {
      const { thread: deleted } = await deleteThread(thread.id)
      threadPage.threadDeleted(deleted)
      toast.success(t('deleted'))
    }, t('deleteFailed'))
  }

  return (
    <>
      <button
        type="button"
        className={className}
        onClick={() => setConfirming(true)}
        disabled={busy}
      >
        {children}
      </button>
      <PostDialog
        open={confirming}
        icon={<TrashLinesIcon />}
        tone="red"
        title={t('title')}
        description={
          hasReplies ? t('descriptionWithReplies') : t('description')
        }
        onClose={() => setConfirming(false)}
        button={
          <button
            type="button"
            className={`btn-s ${modalStyles.delete}`}
            onClick={remove}
          >
            {hasReplies ? t('confirmWithReplies') : t('confirm')}
          </button>
        }
      />
    </>
  )
}
