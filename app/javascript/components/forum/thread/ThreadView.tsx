import React from 'react'
import type { ForumThread, ThreadsShowProps } from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import {
  forumPath,
  threadListPath,
  threadPath,
  withPage,
} from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { Pagination } from '../common/Pagination'
import { Breadcrumbs, type Crumb } from '../layout/Breadcrumbs'
import { ForumColumns } from '../layout/ForumColumns'
import { Post } from '../post/Post'
import { QuoteSelection } from './QuoteSelection'
import { ReadingTracker } from './ReadingTracker'
import { ReplyLink } from './ReplyLink'
import { ScrollToPost } from './ScrollToPost'
import { ThreadGlance } from './ThreadGlance'
import { ThreadHeader } from './ThreadHeader'
import { ThreadViewBeacon } from './ThreadViewBeacon'
import styles from './ThreadView.module.css'

export function ThreadView({
  thread,
  posts,
  viewerState,
  participants,
  moderation,
  postNumber,
}: ThreadsShowProps) {
  const handlesByNumber = new Map(
    posts.results.map((post) => [
      post.number,
      post.isDeleted && !post.author
        ? 'a deleted post'
        : userOrDeleted(post.author).handle,
    ])
  )

  return (
    <div className={styles.page}>
      <Breadcrumbs crumbs={crumbsFor(thread)} />
      <ThreadHeader thread={thread} />
      <ForumColumns
        side="end"
        sidebarFirst
        sidebarWidth={320}
        sidebar={
          <ThreadGlance
            thread={thread}
            participants={participants}
            viewerState={viewerState}
            moderation={moderation}
          />
        }
      >
        {thread.isDeleted && (
          <p className={styles.deletedNotice} role="status">
            This thread was deleted by its author. Only moderators can see it.
          </p>
        )}
        <section aria-label="Posts">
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
        {(viewerState?.canReply ?? (!thread.isClosed && !thread.isDeleted)) && (
          <div className={styles.replyBar}>
            <ReplyLink
              target={{
                thread: {
                  id: thread.id,
                  slug: thread.slug,
                  title: thread.title,
                },
              }}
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
    </div>
  )
}

// Forum > category (> area) > track.
function crumbsFor(thread: ForumThread): Crumb[] {
  const { category, track } = thread
  const crumbs: Crumb[] = [{ label: 'Forum', href: forumPath() }]
  if (category.parent) {
    crumbs.push({
      label: category.parent.name,
      href: threadListPath({ category: category.parent }),
    })
  }
  crumbs.push({ label: category.name, href: threadListPath({ category }) })
  if (track) {
    crumbs.push({
      label: track.title,
      href: threadListPath({ category, track: track.slug }),
    })
  }
  return crumbs
}
