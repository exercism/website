import React from 'react'
import type { ForumPost, ThreadsShowProps } from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { threadPath, withPage } from '@/utils/forum/urls'
import { isHiddenPost } from '@/utils/forum/hidden-post'
import { canReplyTo, threadRef } from '@/utils/forum/replying'
import { userOrDeleted } from '@/utils/forum/users'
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
import styles from './ThreadView.module.css'

export function ThreadView({
  thread,
  posts,
  viewerState,
  moderation,
  postNumber,
}: ThreadsShowProps) {
  const handlesByNumber = new Map(
    posts.results.map((post) => [
      post.number,
      isHiddenPost(post)
        ? hiddenPostName(post)
        : userOrDeleted(post.author).handle,
    ])
  )

  const answer = posts.results.find((post) => post.isResolution)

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
        {thread.isDeleted && (
          <p className={styles.deletedNotice} role="status">
            This thread was deleted by its author. Only moderators can see it.
          </p>
        )}
        <section aria-label="Posts" className={styles.posts}>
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
              answer={answer}
            />
          ))}
        </section>
        <Pagination
          meta={posts.meta}
          hrefFor={(page) => withPage(threadPath(thread), page)}
          only={THREAD_POSTS_PROPS}
        />
        {canReplyTo(thread, viewerState) && (
          <div className={styles.replyBar}>
            <ReplyLink
              target={{ thread: threadRef(thread) }}
              className="btn-primary btn-s"
            >
              Reply to this thread
            </ReplyLink>
          </div>
        )}
      </ForumColumns>
      <ReadingTracker threadId={thread.id} posts={posts.results} />
      <ThreadViewBeacon threadId={thread.id} />
      <QuoteSelection thread={thread} />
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

function hiddenPostName(post: ForumPost): string {
  if (post.isBeingChecked) return 'a post being checked'

  return 'a deleted post'
}
