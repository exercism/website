import { router } from '@inertiajs/react'
import { create } from 'zustand'
import i18n from '@/i18n/i18n'
import type {
  ForumDraft,
  ForumThreadRef,
  ReplyTo,
  ThreadsShowProps,
} from '@/components/forum/types'

export interface ReplyDockTarget {
  thread: ForumThreadRef
  replyTo?: ReplyTo
  // Set when the dock edits a post. An edit has no draft.
  edit?: { id: number; number: number; initialMarkdown: string }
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
  // Whether the post being edited has changes that closing would lose.
  hasUnsavedEdit: boolean
  close: () => void
}

/**
 * The composer for replies and edits, docked to the bottom of the screen. Reply
 * links, Edit buttons and the Quote button open it through `openReplyDock()`,
 * and `ReplyDock`, in the forum's layout, renders it. Closing it keeps a reply's draft.
 */
export const useReplyDock = create<ReplyDockStore>()((set) => ({
  target: null,
  draft: undefined,
  quote: null,
  hasUnsavedEdit: false,
  close: () =>
    set({ target: null, draft: undefined, quote: null, hasUnsavedEdit: false }),
}))

let nextQuoteId = 1

// Opens the dock, or points the open dock at a new post. A quote is added to
// whatever the dock already holds. Only call this for a user who can post.
export function openReplyDock(
  target: ReplyDockTarget,
  newQuote?: Omit<DockQuote, 'id'>
): void {
  const { target: current } = useReplyDock.getState()
  // Pressing Edit again on the post being edited changes nothing.
  if (!newQuote && target.edit && current?.edit?.id === target.edit.id) {
    return
  }
  // A quote is added to a post that is being edited too.
  const keepsEdit = !!newQuote && current?.thread.id === target.thread.id
  if (!keepsEdit && !confirmLosingEdit()) {
    return
  }
  const isSameThread =
    current?.thread.id === target.thread.id &&
    (keepsEdit || (!current.edit && !target.edit))
  const quote = newQuote ? { id: nextQuoteId++, ...newQuote } : null

  // A quote into an open dock for the same thread keeps the post being replied to.
  useReplyDock.setState({
    target: quote && isSameThread ? current : target,
    ...(quote ? { quote } : {}),
  })

  if (!isSameThread) {
    useReplyDock.setState({
      draft: target.edit ? null : undefined,
      quote,
      hasUnsavedEdit: false,
    })
    if (!target.edit) {
      loadDraft(target.thread.id)
    }
  }
}

// Asks before changes to a post are lost. True if there are none.
export function confirmLosingEdit(): boolean {
  return (
    !useReplyDock.getState().hasUnsavedEdit ||
    window.confirm(i18n.t('hooks/forum/use-reply-dock.ts:discardEdit'))
  )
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
      setDraft((page.props as unknown as ThreadsShowProps).replyDraft ?? null),
    onHttpException: () => false,
    onNetworkError: () => false,
    onFinish: () => setDraft(null),
  })
}
