import React from 'react'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'
import { useAnswerToggle } from '@/hooks/forum/use-answer-toggle'
import { openReplyDock } from '@/hooks/forum/use-reply-dock'
import { useViewer } from '@/hooks/forum/use-viewer'
import { isModeratedPost } from '@/utils/forum/hidden-post'
import { canReplyTo, threadRef } from '@/utils/forum/replying'
import { userOrDeleted } from '@/utils/forum/users'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { preloadMarkdownEditor } from '../composer/MarkdownEditor'
import { PencilIcon, ReplyIcon, SquareTickIcon } from '../icons'
import { ReplyLink } from './ReplyLink'
import { ActionTip } from '../common/ActionTip'
import { CopyLinkButton } from './CopyLinkButton'
import { DeletePostButton, LockedDeleteButton } from './DeletePostButton'
import { FlagButton } from './FlagButton'
import { LikeButton } from './LikeButton'
import styles from './PostActions.module.css'

interface PostActionsProps {
  post: ForumPost
  thread: ForumThread
  viewerState: ThreadViewerState | null
  // The post was just unmarked as the answer.
  answerUnmarked?: boolean
}

export function PostActions({
  post,
  thread,
  viewerState,
  answerUnmarked = false,
}: PostActionsProps) {
  const { t } = useAppTranslation('components/forum/post/PostActions.tsx')
  const { busy, toggle } = useAnswerToggle(post, thread)

  const ref = threadRef(thread)
  const isOpeningPost = post.number === 1
  const isModerated = isModeratedPost(post)
  const canEdit = viewerState?.editablePostIds.includes(post.id) ?? false
  const canDelete = viewerState?.deletablePostIds.includes(post.id) ?? false
  const canMarkResolution =
    (viewerState?.canMarkResolution ?? false) &&
    !isOpeningPost &&
    // The answer's own tag unmarks it.
    !post.isResolution &&
    !post.isDeleted &&
    !thread.isDeleted &&
    !isModerated
  // Signed-out visitors see the button, and it takes them to sign in. Nobody can
  // flag their own post, or a post in a deleted thread.
  const viewer = useViewer()
  const isOwnPost =
    viewer !== null &&
    post.author?.handle.toLowerCase() === viewer.handle.toLowerCase()
  const canFlag =
    !isOwnPost &&
    !thread.isDeleted &&
    !isModerated &&
    (viewerState?.canReport ?? true)
  const canReply =
    canReplyTo(thread, viewerState) && !post.isDeleted && !isModerated
  // An author can't delete their thread once others have replied, as deleting
  // the opening post deletes the thread. The bin stays, greyed out, to say so.
  const deleteLocked =
    !canDelete && isOwnPost && post.number === 1 && !thread.isDeleted

  return (
    <div className={styles.actions}>
      {canMarkResolution && (
        <ActionTip label={t('markAsTheAnswer')}>
          <button
            type="button"
            className={`${styles.action} ${styles.iconOnly} ${styles.answer} ${
              answerUnmarked ? styles.justUnmarked : ''
            }`}
            aria-label={t('markAsTheAnswer')}
            onClick={toggle}
            disabled={busy}
          >
            <SquareTickIcon className={styles.answerIcon} />
          </button>
        </ActionTip>
      )}
      {canEdit && (
        <ActionTip label={t('edit')}>
          <button
            type="button"
            className={`${styles.action} ${styles.iconOnly}`}
            aria-label={t('edit')}
            onPointerEnter={preloadMarkdownEditor}
            onClick={() =>
              openReplyDock({
                thread: ref,
                edit: {
                  id: post.id,
                  number: post.number,
                  initialMarkdown: post.contentMarkdown,
                },
              })
            }
          >
            <PencilIcon className={styles.icon} />
          </button>
        </ActionTip>
      )}
      {canDelete && <DeletePostButton post={post} thread={thread} />}
      {deleteLocked && <LockedDeleteButton />}
      {!post.isDeleted && (
        <>
          {canFlag && (
            <FlagButton
              post={post}
              isReported={
                viewerState?.reportedPostIds.includes(post.id) ?? false
              }
            />
          )}
          <CopyLinkButton post={post} thread={thread} />
        </>
      )}
      <LikeButton
        post={post}
        isLiked={viewerState?.likedPostIds.includes(post.id) ?? false}
        countOnly={thread.isDeleted || isModerated}
      />
      {canReply && (
        <ReplyLink
          target={{
            thread: ref,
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
          {t('reply')}
        </ReplyLink>
      )}
    </div>
  )
}
