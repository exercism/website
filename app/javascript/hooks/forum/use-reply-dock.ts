import { router } from '@inertiajs/react'
import { create } from 'zustand'
import type {
  ForumDraft,
  ForumThreadRef,
  ReplyTo,
  ThreadsShowProps,
} from '@/components/forum/types'

export interface ReplyDockTarget {
  thread: ForumThreadRef
  replyTo?: ReplyTo
}

export interface DockQuote {
  // A new id for every quote, so quoting the same passage twice adds it twice.
  id: number
  markdown: string
  // The quoted post's author.
  handle: string
}

interface ReplyDockStore {
  target: ReplyDockTarget | null
  // Undefined while loading, and null if there is no draft.
  draft: ForumDraft | null | undefined
  quote: DockQuote | null
  close: () => void
}

/**
 * The reply composer docked to the bottom of the screen. Reply links and the
 * Quote button open it through `openReplyDock()`, and `ReplyDock`, in the
 * forum's layout, renders it. Closing it keeps the draft.
 */
export const useReplyDock = create<ReplyDockStore>()((set) => ({
  target: null,
  draft: undefined,
  quote: null,
  close: () => set({ target: null, draft: undefined, quote: null }),
}))

let nextQuoteId = 1

// Opens the dock, or points the open dock at a new post. A quote is added to
// whatever the dock already holds. Only call this for a user who can post.
export function openReplyDock(
  target: ReplyDockTarget,
  newQuote?: Omit<DockQuote, 'id'>
): void {
  const { target: current } = useReplyDock.getState()
  const isSameThread = current?.thread.id === target.thread.id
  const quote = newQuote ? { id: nextQuoteId++, ...newQuote } : null

  // A quote into an open dock for the same thread keeps the post being replied to.
  useReplyDock.setState({
    target: quote && isSameThread ? current : target,
    ...(quote ? { quote } : {}),
  })

  if (!isSameThread) {
    useReplyDock.setState({ draft: undefined, quote })
    loadDraft(target.thread.id)
  }
}

// The dock only opens from the thread's own page, which has the draft as an
// optional prop.
function loadDraft(threadId: number): void {
  const setDraft = (draft: ForumDraft | null) => {
    const { target, draft: loaded } = useReplyDock.getState()
    if (target?.thread.id === threadId && loaded === undefined) {
      useReplyDock.setState({ draft })
    }
  }

  router.reload({
    only: ['reply_draft'],
    onSuccess: (page) =>
      setDraft((page.props as unknown as ThreadsShowProps).reply_draft ?? null),
    onHttpException: () => false,
    onNetworkError: () => false,
    onFinish: () => setDraft(null),
  })
}
