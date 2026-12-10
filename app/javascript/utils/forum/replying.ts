import type {
  ForumThreadRef,
  ThreadViewerState,
} from '@/components/forum/types'

// Signed-out visitors have no viewerState, and can't reply.
export function canReplyTo(viewerState: ThreadViewerState | null): boolean {
  return viewerState?.canReply ?? false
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
