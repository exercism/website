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
  // Set when the dock edits a post. An edit has no draft.
  edit?: { id: number; number: number; initialMarkdown: string }
}

export interface DockQuote {
  // A new id for every quote, so quoting the same passage twice adds it twice.
  id: number
  markdown: string
}

interface ReplyDockStore {
  target: ReplyDockTarget | null
  // Undefined while loading, and null if there is no draft.
  draft: ForumDraft | null | undefined
  quote: DockQuote | null
  // Whether the post being edited has changes that closing would lose.
  hasUnsavedEdit: boolean
  // What to do once the user agrees to lose those changes. ReplyDock asks
  // while it is set.
  pendingDiscard: (() => void) | null
  // A thread that was deleted while its page was open. Its replies can't be
  // posted, but what was written stays in the dock to copy.
  goneThreadId: number | null
  // Only phones show the dock minimised, as a bar.
  isMinimised: boolean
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
  pendingDiscard: null,
  goneThreadId: null,
  isMinimised: false,
  close: () =>
    set({
      target: null,
      draft: undefined,
      quote: null,
      hasUnsavedEdit: false,
      pendingDiscard: null,
      isMinimised: false,
    }),
}))

let nextQuoteId = 1

// Opens the dock, or points the open dock at a new post. A quote is added to
// whatever the dock already holds. Only call this for a user who can post.
export function openReplyDock(
  target: ReplyDockTarget,
  newQuote?: Omit<DockQuote, 'id'>
): void {
  const { target: current } = useReplyDock.getState()
  // Pressing Edit again on the post being edited only brings a minimised dock back.
  if (!newQuote && target.edit && current?.edit?.id === target.edit.id) {
    useReplyDock.setState({ isMinimised: false })
    return
  }
  // A quote is added to a post that is being edited too.
  const keepsEdit = !!newQuote && current?.thread.id === target.thread.id
  if (keepsEdit) {
    showInDock(target, newQuote, true)
  } else {
    confirmLosingEdit(() => showInDock(target, newQuote, false))
  }
}

function showInDock(
  target: ReplyDockTarget,
  newQuote: Omit<DockQuote, 'id'> | undefined,
  keepsEdit: boolean
): void {
  const { target: current } = useReplyDock.getState()
  const isSameThread =
    current?.thread.id === target.thread.id &&
    (keepsEdit || (!current.edit && !target.edit))
  const quote = newQuote ? { id: nextQuoteId++, ...newQuote } : null

  // A quote into an open dock for the same thread keeps the post being replied to.
  useReplyDock.setState({
    target: quote && isSameThread ? current : target,
    isMinimised: false,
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

// Does then straight away if the post being edited has no unsaved changes.
// Otherwise ReplyDock asks first, and does it if the user agrees.
export function confirmLosingEdit(then: () => void): void {
  if (useReplyDock.getState().hasUnsavedEdit) {
    useReplyDock.setState({ pendingDiscard: then })
  } else {
    then()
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
      setDraft((page.props as unknown as ThreadsShowProps).replyDraft ?? null),
    onHttpException: () => false,
    onNetworkError: () => false,
    onFinish: () => setDraft(null),
  })
}
