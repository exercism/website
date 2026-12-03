import React from 'react'
import type {
  ForumCategory,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import {
  categoryPath,
  forumPath,
  threadPath,
  withPage,
} from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { Pagination } from '../common/Pagination'
import { Breadcrumbs, type Crumb } from '../layout/Breadcrumbs'
import { Post } from '../post/Post'
import { QuoteSelection } from './QuoteSelection'
import { ReadingTracker } from './ReadingTracker'
import { ReplyLink } from './ReplyLink'
import { ScrollToPost } from './ScrollToPost'
import { ThreadHeader } from './ThreadHeader'
import { ThreadViewBeacon } from './ThreadViewBeacon'
import styles from './ThreadView.module.css'

export function ThreadView({
  thread,
  posts,
  viewerState,
  parentCategory,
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
      <Breadcrumbs crumbs={crumbsFor(thread, parentCategory)} />
      <ThreadHeader thread={thread} />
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
              thread: { id: thread.id, slug: thread.slug, title: thread.title },
            }}
            className="btn-primary btn-s"
          >
            Reply to this thread
          </ReplyLink>
        </div>
      )}
      <ReadingTracker threadId={thread.id} posts={posts.results} />
      <ThreadViewBeacon threadId={thread.id} />
      <QuoteSelection thread={thread} />
      {postNumber && <ScrollToPost postNumber={postNumber} />}
    </div>
  )
}

function crumbsFor(thread: ForumThread, parent: ForumCategory | null): Crumb[] {
  const crumbs: Crumb[] = [{ label: 'Forum', href: forumPath() }]
  if (parent) {
    crumbs.push({ label: parent.name, href: categoryPath(parent) })
  }
  crumbs.push({
    label: thread.category.name,
    href: categoryPath(thread.category),
  })
  return crumbs
}
