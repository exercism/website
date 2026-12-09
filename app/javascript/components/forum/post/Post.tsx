import React from 'react'
import { Link } from '@inertiajs/react'
import { Reputation } from '@/components/common/Reputation'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { RoleTag } from '@/components/forum/common/RoleTag'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'
import { useJustChanged } from '@/hooks/forum/use-just-changed'
import { useViewer } from '@/hooks/forum/use-viewer'
import { usePostSelection } from '@/hooks/forum/use-post-selection'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadPath } from '@/utils/forum/urls'
import { isHiddenPost, isModeratedPost } from '@/utils/forum/hidden-post'
import { userOrDeleted } from '@/utils/forum/users'
import { AnswerBox } from './AnswerBox'
import { PostLink } from './PostLink'
import { AnswerTag, UnmarkedTag } from './AnswerTag'
import { HiddenPostPlaceholder } from './HiddenPostPlaceholder'
import { MarkdownContent } from './MarkdownContent'
import { PostModerationNote } from './PostModerationNote'
import { PostActions } from './PostActions'
import { AuthorAvatar, AuthorName } from './PostAuthor'
import { PostEditedNote } from './PostEditedNote'
import { LockIcon } from '../icons'
import styles from './Post.module.css'

interface PostProps {
  post: ForumPost
  thread: ForumThread
  viewerState: ThreadViewerState | null
  // The post being replied to, when it is on the same page.
  replyToHandle?: string
  // The thread's answer, when it is on the same page.
  answer?: ForumPost
}

export function Post({
  post,
  thread,
  viewerState,
  replyToHandle,
  answer,
}: PostProps) {
  // Just marked or unmarked as the answer.
  const answerChanged = useJustChanged(post.isResolution)
  // The tag's emphasis is shorter.
  const justMarked = useJustChanged(post.isResolution, 900)
  const viewer = useViewer()
  const selection = usePostSelection()

  // Others see a post being checked as a message, and only moderators get
  // a deleted post's content and author.
  if (isHiddenPost(post)) {
    return <HiddenPostPlaceholder post={post} />
  }

  const isResolution = post.isResolution
  const author = userOrDeleted(post.author)
  // The post that started the thread.
  const isOriginal = post.number === 1
  // A moderator is choosing posts to move. The opening post stays, as the thread
  // would have no start without it.
  const isChoosing = selection.threadId === thread.id
  const canChoose = isChoosing && !isOriginal
  const isChosen = canChoose && selection.postIds.includes(post.id)

  return (
    <article
      // Anywhere on the post chooses it, apart from its links and buttons.
      onClick={
        canChoose
          ? (event) => {
              if (
                !(event.target as Element).closest('a, button, input, label')
              ) {
                selection.toggle(post.id)
              }
            }
          : undefined
      }
      id={`post-${post.number}`}
      className={`${styles.post} ${isResolution ? styles.resolution : ''} ${
        isResolution && answerChanged ? styles.justAnswered : ''
      } ${post.isDeleted ? styles.deleted : ''} ${
        canChoose ? styles.choosable : ''
      } ${isChosen ? styles.chosen : ''}`}
      data-post-number={post.number}
      data-post-id={post.id}
      data-post-handle={author.handle}
      data-post-avatar={author.avatarUrl}
      data-post-answer={isResolution || undefined}
      data-post-deleted={post.isDeleted || undefined}
      data-post-moderated={isModeratedPost(post) || undefined}
    >
      {canChoose && (
        <label
          className={`${styles.choose} ${isChosen ? styles.chooseOn : ''}`}
        >
          <input
            type="checkbox"
            checked={isChosen}
            onChange={() => selection.toggle(post.id)}
          />
          Move this post
        </label>
      )}
      {isChoosing && !canChoose && (
        <p className={`${styles.choose} ${styles.chooseLocked}`}>
          <LockIcon />
          The opening post stays with its thread, so it can&apos;t move
        </p>
      )}
      <AuthorAvatar author={author} />
      <div className={styles.body}>
        <header className={styles.header}>
          <AuthorName author={author} />
          {post.author && <Reputation value={post.author.reputation} />}
          <RoleTag user={author} large />
          {post.replyToPostNumber && post.replyToPostNumber > 1 && (
            <PostLink
              thread={thread}
              number={post.replyToPostNumber}
              className={styles.replyTo}
            >
              replying to {replyToHandle ?? `#${post.replyToPostNumber}`}
            </PostLink>
          )}
          <span className={styles.spacer} />
          {!isResolution && answerChanged && <UnmarkedTag />}
          <span role="status" className="sr-only">
            {answerChanged &&
              (isResolution ? 'Marked as the answer' : 'No longer the answer')}
          </span>
          {isResolution && (
            <AnswerTag
              justMarked={justMarked}
              post={post}
              thread={thread}
              canUnmark={
                (viewerState?.canMarkResolution ?? false) && !thread.isDeleted
              }
            />
          )}
          <Link
            href={threadPath(thread, post.number)}
            only={THREAD_POSTS_PROPS}
            className={styles.timestamp}
          >
            <RelativeTime iso={post.createdAt} />
          </Link>
        </header>
        {post.isDeleted && (
          <p className={styles.deletedNote}>
            This post was deleted by its author. Only moderators can see it.
          </p>
        )}
        {post.moderation && (
          <PostModerationNote
            post={post}
            moderation={post.moderation}
            isAuthor={
              viewer !== null &&
              author.handle.toLowerCase() === viewer.handle.toLowerCase()
            }
          />
        )}
        <MarkdownContent
          html={post.contentHtml}
          answerNumber={thread.resolutionPost?.number}
        />
        {isOriginal && <AnswerBox thread={thread} answer={answer} />}
        <footer className={styles.footer}>
          <PostEditedNote post={post} />
          {!post.isDeleted && (
            <PostActions
              answerUnmarked={answerChanged && !isResolution}
              post={post}
              thread={thread}
              viewerState={viewerState}
            />
          )}
        </footer>
      </div>
    </article>
  )
}
