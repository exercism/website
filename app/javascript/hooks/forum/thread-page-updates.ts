import { useEffect, useRef } from 'react'
import { router, usePage } from '@inertiajs/react'
import type {
  ForumPost,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'
import type {
  DeletePostResult,
  ReplyResult,
  ResolutionResult,
  WatchResult,
} from '@/utils/forum/api'
import { THREAD_LIVE_PROPS } from '@/utils/forum/partial-reloads'
import { categoryPath, threadPath } from '@/utils/forum/urls'

/**
 * Every change a write makes to the thread page's props is made here. A
 * component sends the write to the API, and then calls one of these with what
 * the API returned. The thread page is never reloaded, so what each write
 * changes on it is listed here:
 *
 * - postAdded: the post joins the page, unless a live refresh has already
 *   brought it. The thread's counts and last poster change, the writer can
 *   edit and delete the post, and the page scrolls to it. The URL becomes the
 *   post's URL. If the post doesn't fit on the page, the browser visits the
 *   post's URL instead.
 * - postChanged: the post's content, edit time and revision count, and the
 *   thread, whose answer box quotes the answer.
 * - postDeleted: a reply leaves the page, and replies to it lose their link
 *   to it. An opening post its author deleted becomes a placeholder. The
 *   thread's counts, last poster and resolution change, and the moderators'
 *   box stops counting the post as one to check. If deleting the
 *   opening post deleted the thread, the browser goes to its category.
 * - resolutionChanged: the thread's resolution, and the posts that were or are
 *   now the resolution.
 * - threadChanged: the thread, after a moderator changed its category, track
 *   or exercise.
 * - watchChanged: whether the user is watching the thread, and the thread's
 *   watchers count.
 * - likeChanged: the post's likes, the thread's total and whether the user likes
 *   the post. It is called as soon as the heart is clicked, and again with the
 *   server's count.
 * - postReported: the post as the server now sends it to the user who
 *   reported it, and its flag turns red.
 * - threadDeleted: the browser goes to the thread's category.
 *
 * Each update is made in one step, with the props the page has at that moment.
 * If the browser has moved to another page by then, it changes nothing.
 */

type PageProps = ThreadsShowProps & Record<string, unknown>

// What each update changes in the page's props. These are pure, so the tests
// call them directly.

export function isThreadPage(
  props: Record<string, unknown>,
  threadId: number
): props is PageProps {
  const { thread, posts } = props as Partial<ThreadsShowProps>
  return thread?.id === threadId && posts !== undefined
}

// A new reply is at the end of the thread. It can be added to this page if
// this is the last page and the page isn't full.
export function hasRoomForReply({ posts }: ThreadsShowProps): boolean {
  const { currentPage, totalPages, perPage } = posts.meta
  return (
    perPage !== undefined &&
    currentPage === totalPages &&
    posts.results.length < perPage
  )
}

function hasPost({ posts }: ThreadsShowProps, postId: number): boolean {
  return posts.results.some(({ id }) => id === postId)
}

export function withPostAdded(
  props: PageProps,
  { post, thread, viewerState: writerState }: ReplyResult
): PageProps {
  const viewerState = props.viewerState && {
    ...props.viewerState,
    editablePostIds: union(
      props.viewerState.editablePostIds,
      writerState.editablePostIds
    ),
    deletablePostIds: union(
      props.viewerState.deletablePostIds,
      writerState.deletablePostIds
    ),
    isWatching: writerState.isWatching,
  }
  return {
    ...props,
    thread,
    posts: hasPost(props, post.id)
      ? replacePosts(props.posts, [post])
      : {
          results: [...props.posts.results, post],
          meta: {
            ...props.posts.meta,
            totalCount: props.posts.meta.totalCount + 1,
          },
        },
    viewerState: viewerState,
    // The page scrolls to the post in postNumber.
    postNumber: post.number,
    // The server deleted the draft when it saved the reply.
    ...('replyDraft' in props ? { replyDraft: null } : {}),
  }
}

export function withPostChanged(
  props: PageProps,
  { post, thread }: { post: ForumPost; thread: ForumThread }
): PageProps {
  return { ...props, thread, posts: replacePosts(props.posts, [post]) }
}

// post is the placeholder of an opening post its author deleted, or null
// when a reply was removed.
export function withPostDeleted(
  props: PageProps,
  postId: number,
  { post, thread }: { post: ForumPost | null; thread: ForumThread }
): PageProps {
  const viewerState = props.viewerState && {
    ...props.viewerState,
    editablePostIds: without(props.viewerState.editablePostIds, postId),
    deletablePostIds: without(props.viewerState.deletablePostIds, postId),
  }
  const deleted = props.posts.results.find(({ id }) => id === postId)
  const moderation = props.moderation && {
    ...props.moderation,
    postsToCheck: props.moderation.postsToCheck.filter(
      (number) => number !== deleted?.number
    ),
  }
  return {
    ...props,
    thread,
    posts: post
      ? replacePosts(props.posts, [post])
      : removePost(props.posts, postId),
    viewerState: viewerState,
    moderation,
  }
}

export function withResolutionChanged(
  props: PageProps,
  { thread, posts }: ResolutionResult
): PageProps {
  return { ...props, thread, posts: replacePosts(props.posts, posts) }
}

export function withThreadChanged(
  props: PageProps,
  thread: ForumThread
): PageProps {
  return { ...props, thread }
}

export function withWatchChanged(
  props: PageProps,
  { isWatching, watchersCount }: WatchResult
): PageProps {
  return {
    ...props,
    thread: { ...props.thread, watchersCount },
    viewerState: props.viewerState && { ...props.viewerState, isWatching },
  }
}

export function withPostReported(
  props: PageProps,
  reported: ForumPost
): PageProps {
  return {
    ...props,
    posts: {
      ...props.posts,
      results: props.posts.results.map((post) =>
        post.id === reported.id ? reported : post
      ),
    },
    viewerState: props.viewerState && {
      ...props.viewerState,
      reportedPostIds: union(props.viewerState.reportedPostIds, [reported.id]),
    },
  }
}

export function withLikeChanged(
  props: PageProps,
  postId: number,
  isLiked: boolean,
  likesCount: number
): PageProps {
  const post = props.posts.results.find(({ id }) => id === postId)
  if (!post) {
    return props
  }
  const likedPostIds = props.viewerState?.likedPostIds ?? []
  return {
    ...props,
    thread: {
      ...props.thread,
      likesCount: Math.max(
        props.thread.likesCount + likesCount - post.likesCount,
        0
      ),
    },
    posts: replacePosts(props.posts, [{ ...post, likesCount }]),
    viewerState: props.viewerState && {
      ...props.viewerState,
      likedPostIds: isLiked
        ? union(likedPostIds, [postId])
        : without(likedPostIds, postId),
    },
  }
}

function removePost(
  posts: ThreadsShowProps['posts'],
  postId: number
): ThreadsShowProps['posts'] {
  const removed = posts.results.find(({ id }) => id === postId)
  if (!removed) {
    return posts
  }
  return {
    results: posts.results
      .filter(({ id }) => id !== postId)
      .map((post) =>
        post.replyToPostNumber === removed.number
          ? { ...post, replyToPostNumber: null }
          : post
      ),
    meta: { ...posts.meta, totalCount: Math.max(posts.meta.totalCount - 1, 0) },
  }
}

function replacePosts(
  posts: ThreadsShowProps['posts'],
  changed: ForumPost[]
): ThreadsShowProps['posts'] {
  return {
    ...posts,
    results: posts.results.map(
      (post) => changed.find((c) => c.id === post.id) ?? post
    ),
  }
}

const union = (ids: number[], more: number[]) =>
  Array.from(new Set([...ids, ...more]))
const without = (ids: number[], id: number) => ids.filter((i) => i !== id)

// Applies a change to the thread page's props, if the browser is still on that
// thread's page when the change comes to be made. No other prop changes, and
// the scroll position and the page's state stay as they are. With a url, it
// also changes the URL of the history entry that Inertia manages, so Back and
// Forward keep working and no request is made.
function updateThreadPage(
  threadId: number,
  change: (props: PageProps) => PageProps,
  { url, onSuccess }: { url?: string; onSuccess?: () => void } = {}
): void {
  router.replace({
    preserveScroll: true,
    preserveState: true,
    ...(url ? { url } : {}),
    ...(onSuccess ? { onSuccess } : {}),
    props: (current: Record<string, unknown>) =>
      isThreadPage(current, threadId) ? change(current) : current,
  })
}

// Inertia drops a live refresh that is under way when the URL changes, and it
// may have held someone else's reply. This asks again, as a live refresh does.
function refreshThreadPage(): void {
  router.reload({ only: THREAD_LIVE_PROPS, preserveErrors: true })
}

export interface ThreadPageUpdates {
  postAdded: (result: ReplyResult) => void
  postChanged: (result: { post: ForumPost; thread: ForumThread }) => void
  postDeleted: (postId: number, result: DeletePostResult) => void
  resolutionChanged: (result: ResolutionResult) => void
  threadChanged: (thread: ForumThread) => void
  watchChanged: (threadId: number, result: WatchResult) => void
  likeChanged: (post: ForumPost, isLiked: boolean, likesCount: number) => void
  postReported: (post: ForumPost) => void
  threadDeleted: (thread: ForumThread) => void
}

export function useThreadPageUpdates(): ThreadPageUpdates {
  // The page can change while a request is in flight, so the updates read the
  // page as it is when they are called.
  const page = usePage()
  const current = useRef(page)
  useEffect(() => {
    current.current = page
  })

  return {
    postAdded: (result) => {
      const { props } = current.current
      if (
        isThreadPage(props, result.thread.id) &&
        (hasPost(props, result.post.id) || hasRoomForReply(props))
      ) {
        updateThreadPage(result.thread.id, (p) => withPostAdded(p, result), {
          url: threadPath(result.thread, result.post.number),
          onSuccess: refreshThreadPage,
        })
      } else {
        router.visit(threadPath(result.thread, result.post.number))
      }
    },
    postChanged: (result) =>
      updateThreadPage(result.post.threadId, (props) =>
        withPostChanged(props, result)
      ),
    postDeleted: (postId, result) =>
      result.isThreadDeleted
        ? router.visit(categoryPath(result.thread.category))
        : updateThreadPage(result.thread.id, (props) =>
            withPostDeleted(props, postId, result)
          ),
    resolutionChanged: (result) =>
      updateThreadPage(result.thread.id, (props) =>
        withResolutionChanged(props, result)
      ),
    threadChanged: (thread) =>
      updateThreadPage(thread.id, (props) => withThreadChanged(props, thread)),
    watchChanged: (threadId, result) =>
      updateThreadPage(threadId, (props) => withWatchChanged(props, result)),
    likeChanged: (post, isLiked, likesCount) =>
      updateThreadPage(post.threadId, (props) =>
        withLikeChanged(props, post.id, isLiked, likesCount)
      ),
    postReported: (post) =>
      updateThreadPage(post.threadId, (props) => withPostReported(props, post)),
    threadDeleted: (thread) => router.visit(categoryPath(thread.category)),
  }
}
