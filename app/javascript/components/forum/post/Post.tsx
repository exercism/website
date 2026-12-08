import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { HandleWithFlair } from '@/components/common/HandleWithFlair'
import { Reputation } from '@/components/common/Reputation'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { RoleTag, isStaff } from '@/components/forum/common/RoleTag'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
  ThreadViewerState,
} from '@/components/forum/types'
import { useJustChanged } from '@/hooks/forum/use-just-changed'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadPath } from '@/utils/forum/urls'
import { isHiddenPost } from '@/utils/forum/hidden-post'
import { userOrDeleted } from '@/utils/forum/users'
import { AnswerBox } from '../thread/AnswerBox'
import { PostLink } from '../thread/PostLink'
import { AnswerTag, UnmarkedTag } from './AnswerTag'
import { MarkdownContent } from './MarkdownContent'
import { PostActions } from './PostActions'
import { PostEditedNote } from './PostEditedNote'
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

  // Nobody sees a post that is being checked, and only moderators get a deleted
  // post's content and author.
  if (isHiddenPost(post)) {
    return <HiddenPostPlaceholder post={post} />
  }

  const isResolution = post.isResolution
  const author = userOrDeleted(post.author)
  // The post that started the thread.
  const isOriginal = post.number === 1

  return (
    <article
      id={`post-${post.number}`}
      className={`${styles.post} ${isResolution ? styles.resolution : ''} ${
        isResolution && answerChanged ? styles.justAnswered : ''
      } ${post.isDeleted ? styles.deleted : ''}`}
      data-post-number={post.number}
      data-post-id={post.id}
      data-post-handle={author.handle}
      data-post-avatar={author.avatarUrl}
      data-post-answer={isResolution || undefined}
      data-post-deleted={post.isDeleted || undefined}
    >
      <AuthorAvatar author={author} />
      <div className={styles.body}>
        <header className={styles.header}>
          {author.profileUrl ? (
            <a href={author.profileUrl} className={styles.handle}>
              <AuthorHandle author={author} />
            </a>
          ) : (
            <span className={styles.handle}>
              <AuthorHandle author={author} />
            </span>
          )}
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
        <MarkdownContent
          html={post.contentHtml}
          answerNumber={thread.resolutionPost?.number}
        />
        {isOriginal && thread.resolutionPost && (
          <AnswerBox
            thread={thread}
            number={thread.resolutionPost.number}
            answer={answer}
          />
        )}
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

// A hidden reply keeps its place, so post numbers and links to it still work. It
// says nothing about who wrote it.
function HiddenPostPlaceholder({ post }: { post: ForumPost }) {
  return (
    <article
      id={`post-${post.number}`}
      className={`${styles.post} ${styles.placeholder}`}
      data-post-number={post.number}
      data-post-id={post.id}
    >
      <span className={styles.avatar} aria-hidden="true" />
      <p className={styles.placeholderText}>
        {post.isBeingChecked
          ? 'This post is being checked by a moderator'
          : 'This post was deleted by its author'}
      </p>
    </article>
  )
}

function AuthorHandle({ author }: { author: ForumUser }) {
  // Staff have a tag beside their name in place of the icon.
  if (!author.flair || isStaff(author)) {
    return <>{author.handle}</>
  }
  return (
    <HandleWithFlair handle={author.handle} flair={author.flair} size="small" />
  )
}

// Users without a public profile have no page to link to.
function AuthorAvatar({ author }: { author: ForumUser }) {
  const avatar = <Avatar src={author.avatarUrl} className="w-[44px] h-[44px]" />
  if (!author.profileUrl) {
    return <span className={styles.avatar}>{avatar}</span>
  }
  return (
    <a
      href={author.profileUrl}
      className={styles.avatar}
      aria-hidden="true"
      tabIndex={-1}
    >
      {avatar}
    </a>
  )
}
