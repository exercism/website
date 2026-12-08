import type {
  ForumThread,
  ForumThreadRef,
  ThreadViewerState,
} from '@/components/forum/types'

// Signed-out visitors have no viewerState. They see the reply links in an open
// thread, and the reply page sends them to sign in.
export function canReplyTo(
  thread: ForumThread,
  viewerState: ThreadViewerState | null
): boolean {
  return viewerState?.canReply ?? (!thread.isClosed && !thread.isDeleted)
}

// What the reply dock keeps of the thread it replies to.
export function threadRef(thread: ForumThreadRef): ForumThreadRef {
  return {
    id: thread.id,
    slug: thread.slug,
    title: thread.title,
    author: thread.author,
  }
}
