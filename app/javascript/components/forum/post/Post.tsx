import React from 'react'
import { Link } from '@inertiajs/react'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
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
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { UserCredentials } from '@/components/user-identity/UserCredentials'
import { AnswerBox } from './AnswerBox'
import { PostLink } from './PostLink'
import { AnswerTag, UnmarkedTag } from './AnswerTag'
import { HiddenPostPlaceholder } from './HiddenPostPlaceholder'
import { MarkdownContent } from './MarkdownContent'
import { PostModerationNote } from './PostModerationNote'
import { DeletedBand } from './DeletePostButton'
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
}

export function Post({ post, thread, viewerState, replyToHandle }: PostProps) {
  // Just marked or unmarked as the answer.
  const answerChanged = useJustChanged(post.isResolution)
  // The tag's emphasis is shorter.
  const justMarked = useJustChanged(post.isResolution, 900)
  // Just edited: the post glows for a moment, as an answer does when marked.
  const justEdited = useJustChanged(post.editedAt ?? null)
  const viewer = useViewer()
  const selection = usePostSelection()
  const { t } = useAppTranslation('components/forum/post/Post.tsx')

  // Others see a post being checked as a message, and only moderators get
  // a deleted post's content and author.
  if (isHiddenPost(post)) {
    return <HiddenPostPlaceholder post={post} />
  }

  const isResolution = post.isResolution
  const author = userOrDeleted(post.author)
  const isAuthor =
    viewer !== null &&
    author.handle.toLowerCase() === viewer.handle.toLowerCase()
  // A flagged post, or one by an author whose posts are being checked, or
  // a reported one, has an amber border, as its band is amber.
  const isFlagged =
    !!post.moderation &&
    ['flagged', 'author_in_purgatory', 'reported'].includes(
      post.moderation.state
    )
  // Its author sees a post others can't see yet faded, so it doesn't look
  // published.
  const isFaded =
    isAuthor &&
    !!post.moderation &&
    ['flagged', 'author_in_purgatory', 'awaiting_check'].includes(
      post.moderation.state
    )
  // The post that started the thread.
  const isOriginal = post.number === 1
  // A moderator is choosing posts to move. The opening post stays, as the thread
  // would have no start without it. The server refuses deleted posts and posts
  // that others don't see as normal, so they have no checkbox.
  const isChoosing = selection.threadId === thread.id
  const canChoose =
    isChoosing && !isOriginal && !post.isDeleted && !isModeratedPost(post)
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
      } ${isChosen ? styles.chosen : ''} ${isFaded ? styles.faded : ''} ${
        justEdited ? styles.justEdited : ''
      } ${isFlagged ? styles.flagged : ''}`}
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
          {t('moveThisPost')}
        </label>
      )}
      {isChoosing && isOriginal && (
        <p className={`${styles.choose} ${styles.chooseLocked}`}>
          <LockIcon />
          {t('openingPostStays')}
        </p>
      )}
      {/* A deleted post, which only moderators see, says so in a band across
          the card's top. */}
      {post.isDeleted && <DeletedBand message={t('deletedNote')} />}
      {/* Why others don't see it as normal, as a band across the card's
          top. */}
      {post.moderation && (
        <PostModerationNote
          post={post}
          moderation={post.moderation}
          isAuthor={isAuthor}
        />
      )}
      <AuthorAvatar author={author} />
      <div className={styles.body}>
        <header className={styles.header}>
          <AuthorName author={author} />
          {post.author && (
            <UserCredentials
              reputation={post.author.reputation}
              flairs={post.author.flairs}
            />
          )}
          {post.replyToPostNumber && post.replyToPostNumber > 1 && (
            <PostLink
              thread={thread}
              number={post.replyToPostNumber}
              className={styles.replyTo}
            >
              {t('replyingTo', {
                name: replyToHandle ?? `#${post.replyToPostNumber}`,
              })}
            </PostLink>
          )}
          <span className={styles.spacer} />
          {!isResolution && answerChanged && <UnmarkedTag />}
          <span role="status" className="sr-only">
            {answerChanged &&
              (isResolution ? t('markedAsTheAnswer') : t('noLongerTheAnswer'))}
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
        <MarkdownContent
          html={post.contentHtml}
          answerNumber={thread.resolutionPost?.number}
        />
        {isOriginal && <AnswerBox thread={thread} />}
        <footer className={styles.footer}>
          <PostEditedNote post={post} />
          {/* A flagged post has no actions. Moderators decide on it in its
              band. */}
          {!post.isDeleted && !isFlagged && (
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
