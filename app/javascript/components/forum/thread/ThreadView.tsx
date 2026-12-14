import React, { useEffect, useState } from 'react'
import { router } from '@inertiajs/react'
import type { ThreadsShowProps } from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { categoryPath, threadPath, withPage } from '@/utils/forum/urls'
import { isHiddenPost } from '@/utils/forum/hidden-post'
import { canReplyTo, threadRef } from '@/utils/forum/replying'
import { userOrDeleted } from '@/utils/forum/users'
import { PAGE_GONE_EVENT } from '@/inertia/page-load-fallback'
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
import { LockIcon, TrashLinesIcon } from '../icons'
import { PostDialog } from '../common/PostDialog'
import { useViewer } from '@/hooks/forum/use-viewer'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'
import { UnwatchModal } from './UnwatchModal'
import styles from './ThreadView.module.css'

export function ThreadView({
  thread,
  posts,
  viewerState,
  moderation,
  postNumber,
  unwatch,
}: ThreadsShowProps) {
  const { t } = useAppTranslation('components/forum/thread/ThreadView.tsx')
  const viewer = useViewer()
  const canReply = canReplyTo(viewerState)
  // The button takes a signed-out visitor to the reply page, which sends them
  // to sign in and back, as Start new thread does.
  const showReplyButton = canReply || (viewer === null && !thread.isLocked)
  useCloseReplyDock(thread.id, canReply)
  const isGone = useIsGone(thread.id)
  const [isGoneDialogOpen, setIsGoneDialogOpen] = useState(false)
  useEffect(() => setIsGoneDialogOpen(isGone), [isGone])
  // The dialog only mentions the reply box when it is open on this thread.
  const isReplying = useReplyDock(
    (state) => state.target?.thread.id === thread.id
  )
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
          />
        }
      >
        <section aria-label={t('posts')} className={styles.posts}>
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
        {thread.isLocked && (
          <p className={styles.lockedBar} role="status">
            <LockIcon className={styles.lockedIcon} />
            {canReply ? t('lockedForModerators') : t('locked')}
          </p>
        )}
        {showReplyButton && (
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
      {unwatch && <UnwatchModal threadId={thread.id} unwatch={unwatch} />}
      <PostDialog
        open={isGoneDialogOpen}
        icon={<TrashLinesIcon />}
        tone="red"
        title={t('goneDialog.title')}
        description={t(
          isReplying
            ? 'goneDialog.descriptionReplying'
            : 'goneDialog.description'
        )}
        cancelLabel={t('goneDialog.close')}
        onClose={() => setIsGoneDialogOpen(false)}
        button={
          <button
            type="button"
            className="btn-primary btn-s"
            onClick={() => router.visit(categoryPath(thread.category))}
          >
            {t('goneDialog.backToCategory')}
          </button>
        }
      />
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

// Someone deleted the thread while it was open, or the viewer can't see it any
// more, so this goes to its category, as it does for whoever deleted it. The
// dock stays open with whatever the viewer was writing.
// Whether the thread was deleted, or hidden from the reader, while the page
// was open. The page stays, so a reply being written can still be copied, and
// the dock can't post it.
function useIsGone(threadId: number): boolean {
  const [isGone, setIsGone] = useState(false)
  useEffect(() => {
    const gone = () => {
      setIsGone(true)
      useReplyDock.setState({ goneThreadId: threadId })
    }
    document.addEventListener(PAGE_GONE_EVENT, gone)
    return () => document.removeEventListener(PAGE_GONE_EVENT, gone)
  }, [threadId])
  return isGone
}
