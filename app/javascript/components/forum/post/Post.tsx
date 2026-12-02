import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { HandleWithFlair } from '@/components/common/HandleWithFlair'
import { Reputation } from '@/components/common/Reputation'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
  ThreadViewerState,
} from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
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
}

export function Post({ post, thread, viewerState, replyToHandle }: PostProps) {
  // Only staff get a deleted post's content and author.
  if (post.is_deleted && !post.author) {
    return <DeletedPostPlaceholder post={post} />
  }

  const isResolution = post.is_resolution
  const author = userOrDeleted(post.author)

  return (
    <article
      id={`post-${post.number}`}
      className={`${styles.post} ${isResolution ? styles.resolution : ''} ${
        post.is_deleted ? styles.deleted : ''
      }`}
      data-post-number={post.number}
      data-post-id={post.id}
      data-post-handle={author.handle}
    >
      <AuthorAvatar author={author} />
      <div className={styles.body}>
        <header className={styles.header}>
          {author.profile_url ? (
            <a href={author.profile_url} className={styles.handle}>
              <AuthorHandle author={author} />
            </a>
          ) : (
            <span className={styles.handle}>
              <AuthorHandle author={author} />
            </span>
          )}
          {post.author && <Reputation value={post.author.reputation} />}
          {post.reply_to_post_number && post.reply_to_post_number > 1 && (
            <Link
              href={threadPath(thread, post.reply_to_post_number)}
              only={THREAD_POSTS_PROPS}
              className={styles.replyTo}
            >
              replying to {replyToHandle ?? `#${post.reply_to_post_number}`}
            </Link>
          )}
          <span className={styles.spacer} />
          {isResolution && (
            <span className={styles.resolutionBadge}>Resolution</span>
          )}
          <Link
            href={threadPath(thread, post.number)}
            only={THREAD_POSTS_PROPS}
            className={styles.timestamp}
          >
            <RelativeTime iso={post.created_at} />
          </Link>
        </header>
        {post.is_deleted && (
          <p className={styles.deletedNote}>
            This post was deleted by its author. Only staff can see it.
          </p>
        )}
        <MarkdownContent html={post.content_html} />
        <footer className={styles.footer}>
          <PostEditedNote post={post} />
          {!post.is_deleted && (
            <PostActions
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

// A deleted reply keeps its place, so post numbers and links to it still work.
function DeletedPostPlaceholder({ post }: { post: ForumPost }) {
  return (
    <article
      id={`post-${post.number}`}
      className={`${styles.post} ${styles.placeholder}`}
      data-post-number={post.number}
      data-post-id={post.id}
    >
      <span className={styles.avatar} aria-hidden="true" />
      <p className={styles.placeholderText}>
        This post was deleted by its author
      </p>
    </article>
  )
}

function AuthorHandle({ author }: { author: ForumUser }) {
  if (!author.flair) {
    return <>{author.handle}</>
  }
  return (
    <HandleWithFlair handle={author.handle} flair={author.flair} size="small" />
  )
}

// Users without a public profile have no page to link to.
function AuthorAvatar({ author }: { author: ForumUser }) {
  const avatar = (
    <Avatar src={author.avatar_url} className="w-[44px] h-[44px]" />
  )
  if (!author.profile_url) {
    return <span className={styles.avatar}>{avatar}</span>
  }
  return (
    <a
      href={author.profile_url}
      className={styles.avatar}
      aria-hidden="true"
      tabIndex={-1}
    >
      {avatar}
    </a>
  )
}
