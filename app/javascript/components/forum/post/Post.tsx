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
import { PostActions } from './PostActions'
import { AuthorAvatar, AuthorName } from './PostAuthor'
import { PostEditedNote } from './PostEditedNote'
import { CornerLeftUpIcon, LockIcon } from '../icons'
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

  // A post being checked, or a deleted opening post, shows as a message.
  if (isHiddenPost(post)) {
    return (
      <HiddenPostPlaceholder
        post={post}
        thread={thread}
        viewerState={viewerState}
      />
    )
  }

  const isResolution = post.isResolution
  const author = userOrDeleted(post.author)
  const isAuthor =
    viewer !== null &&
    author.handle.toLowerCase() === viewer.handle.toLowerCase()
  // A flagged post, one by an author whose posts are being checked, a reported
  // one or one waiting for Jev has a dashed amber border, as its band is amber.
  const isFlagged =
    !!post.moderation &&
    ['flagged', 'author_in_purgatory', 'reported', 'awaiting_check'].includes(
      post.moderation.state
    )
  // Others still see a reported post as normal, so it keeps its actions. The
  // author of a post waiting for Jev can still edit or delete it.
  const hasActions =
    !post.moderation ||
    !['flagged', 'author_in_purgatory'].includes(post.moderation.state)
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
  // would have no start without it. The server refuses posts that others don't
  // see as normal, so they have no checkbox.
  const isChoosing = selection.threadId === thread.id
  const canChoose = isChoosing && !isOriginal && !isModeratedPost(post)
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
      } ${canChoose ? styles.choosable : ''} ${isChosen ? styles.chosen : ''} ${
        isFaded ? styles.faded : ''
      } ${justEdited ? styles.justEdited : ''} ${
        isFlagged ? styles.flagged : ''
      }`}
      tabIndex={-1}
      data-shortcut-item
      data-post-number={post.number}
      data-post-id={post.id}
      data-post-handle={author.handle}
      data-post-avatar={author.avatarUrl}
      data-post-answer={isResolution || undefined}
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
      {/* Why others don't see it as normal, as a band across the card's
          top. */}
      {post.moderation && (
        <PostModerationNote
          post={post}
          thread={thread}
          moderation={post.moderation}
          isAuthor={isAuthor}
          deletesThread={viewerState?.deletingOpeningPostDeletesThread ?? true}
        />
      )}
      <AuthorAvatar author={author} />
      <div className={styles.body}>
        <header className={styles.header}>
          <AuthorName author={author} />
          {post.author && post.author.reputation !== null && (
            <UserCredentials
              reputation={post.author.reputation}
              flairs={post.author.flairs}
            />
          )}
          <span className={styles.spacer} />
          {!isResolution && answerChanged && <UnmarkedTag />}
          <span role="status" className="sr-only">
            {answerChanged &&
              (isResolution
                ? t('markedAsTheResolution')
                : t('noLongerTheResolution'))}
          </span>
          {isResolution && (
            <AnswerTag
              justMarked={justMarked}
              post={post}
              thread={thread}
              canUnmark={viewerState?.canMarkResolution ?? false}
            />
          )}
          {/* Beside the time, with an arrow curving up to the post it replies to. On
              a phone it drops to a line of its own. */}
          {post.replyToPostNumber && post.replyToPostNumber > 1 && (
            <PostLink
              thread={thread}
              number={post.replyToPostNumber}
              className={styles.replyTo}
            >
              <CornerLeftUpIcon className={styles.replyToIcon} />
              {t('replyingTo', {
                name: replyToHandle ?? `#${post.replyToPostNumber}`,
              })}
            </PostLink>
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
          {hasActions && (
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
