import React, { useEffect, useState } from 'react'
import type { ForumThread, ThreadsShowProps } from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadPath, withPage } from '@/utils/forum/urls'
import { isHiddenPost } from '@/utils/forum/hidden-post'
import { canReplyTo, threadRef } from '@/utils/forum/replying'
import { userOrDeleted } from '@/utils/forum/users'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { Pagination } from '../common/Pagination'
import { ForumColumns } from '../layout/ForumColumns'
import { Post } from '../post/Post'
import { QuoteSelection } from './QuoteSelection'
import { ReadingTracker } from './ReadingTracker'
import { ReplyLink } from '../post/ReplyLink'
import { ScrollToPost } from './ScrollToPost'
import { ThreadGlance } from './ThreadGlance'
import { ThreadHeader } from './ThreadHeader'
import { ThreadViewBeacon } from './ThreadViewBeacon'
import { MovePostsBar } from './MovePostsBar'
import { LockIcon, TrashIcon, UndoIcon } from '../icons'
import { RelativeTime } from '../common/RelativeTime'
import { RestoreThreadModal } from './RestoreThreadModal'
import actions from '../post/PostActions.module.css'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import {
  placeholderRestoreThread,
  placeholderThreadDeletedAt,
} from '@/utils/forum/placeholders'
import {
  forgetThreadRecentlyDeleted,
  useThreadRecentlyDeleted,
} from '@/hooks/forum/use-recently-deleted'
import styles from './ThreadView.module.css'

export function ThreadView({
  thread,
  posts,
  viewerState,
  moderation,
  postNumber,
}: ThreadsShowProps) {
  const { t } = useAppTranslation('components/forum/thread/ThreadView.tsx')
  const canReply = canReplyTo(thread, viewerState)
  useCloseReplyDock(thread.id, canReply)
  const handlesByNumber = new Map(
    posts.results.map((post) => [
      post.number,
      isHiddenPost(post)
        ? post.isBeingChecked
          ? t('postBeingChecked')
          : t('deletedPost')
        : userOrDeleted(post.author).handle,
    ])
  )

  return (
    <div className={styles.page}>
      {/* A bar across the whole page, under the breadcrumbs and above the
          title. */}
      {thread.isDeleted && <DeletedThreadBar thread={thread} />}
      <ForumColumns
        header={<ThreadHeader thread={thread} viewerState={viewerState} />}
        side="end"
        sidebarWidth={384}
        sidebar={
          <ThreadGlance
            thread={thread}
            viewerState={viewerState}
            moderation={moderation}
            allPosts={posts.meta.totalPages <= 1 ? posts.results : undefined}
            pagePosts={posts.results}
          />
        }
      >
        {/* A deleted thread's posts are faded, as only moderators see them. */}
        <section
          aria-label={t('posts')}
          className={`${styles.posts} ${thread.isDeleted ? styles.faded : ''}`}
        >
          {posts.results.map((post) => (
            <Post
              key={post.id}
              post={post}
              thread={thread}
              viewerState={viewerState}
              replyToHandle={
                post.replyToPostNumber
                  ? handlesByNumber.get(post.replyToPostNumber)
                  : undefined
              }
            />
          ))}
        </section>
        <Pagination
          meta={posts.meta}
          hrefFor={(page) => withPage(threadPath(thread), page)}
          only={THREAD_POSTS_PROPS}
        />
        {thread.isLocked && !thread.isDeleted && (
          <p className={styles.lockedBar} role="status">
            <LockIcon className={styles.lockedIcon} />
            {canReply ? t('lockedForModerators') : t('locked')}
          </p>
        )}
        {canReply && (
          <div className={styles.replyBar}>
            <ReplyLink
              target={{ thread: threadRef(thread) }}
              className="btn-primary btn-s"
            >
              {t('replyToThisThread')}
            </ReplyLink>
          </div>
        )}
      </ForumColumns>
      <ReadingTracker threadId={thread.id} posts={posts.results} />
      <ThreadViewBeacon threadId={thread.id} />
      <QuoteSelection thread={thread} canReply={canReply} />
      {postNumber && <ScrollToPost postNumber={postNumber} />}
      {moderation && (
        <MovePostsBar
          thread={thread}
          posts={posts.results}
          categories={moderation.categories}
        />
      )}
    </div>
  )
}

// A reply in the dock can't be published once the thread stops taking the
// viewer's replies, such as when a moderator locks it while they write. The
// dock keeps the draft.
function useCloseReplyDock(threadId: number, canReply: boolean) {
  useEffect(() => {
    if (canReply) {
      return
    }
    const { target, close } = useReplyDock.getState()
    if (target?.thread.id === threadId && !target.edit) {
      close()
    }
  }, [threadId, canReply])
}

// A deleted thread. Whoever just deleted it sees "You deleted this thread"
// with Undo, until they leave the page or reload it. Moderators otherwise see
// when a moderator deleted it, and Restore thread, which asks first. An author
// can only delete a thread nobody else has replied to, so moderators don't
// need to see one an author deleted.
function DeletedThreadBar({ thread }: { thread: ForumThread }) {
  const { t } = useAppTranslation('components/forum/thread/ThreadView.tsx')
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()
  const deletedAt = placeholderThreadDeletedAt(thread)
  const justDeleted = useThreadRecentlyDeleted(thread.id)
  const [confirming, setConfirming] = useState(false)

  const restore = () =>
    run(async () => {
      setConfirming(false)
      threadPage.threadChanged(await placeholderRestoreThread(thread))
      forgetThreadRecentlyDeleted(thread.id)
    }, t('restoreFailed'))

  return (
    <div className={styles.deletedBar} role="status">
      <div className={`lg-container ${styles.deletedNotice}`}>
        <TrashIcon className={styles.deletedIcon} />
        <p className={styles.deletedText}>
          {justDeleted ? (
            t('youDeleted')
          ) : (
            <>
              {t('deletedByModerator')} <RelativeTime iso={deletedAt} long />.{' '}
              {t('onlyModerators')}
            </>
          )}
        </p>
        <button
          type="button"
          className={`${actions.action} ${styles.restore}`}
          disabled={busy}
          onClick={justDeleted ? restore : () => setConfirming(true)}
        >
          <UndoIcon className={actions.icon} />
          {justDeleted ? t('undo') : t('restoreThread')}
        </button>
      </div>
      <RestoreThreadModal
        open={confirming}
        thread={thread}
        onRestore={restore}
        onClose={() => setConfirming(false)}
      />
    </div>
  )
}
