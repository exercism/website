import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { ThreadView } from '@/components/forum/thread/ThreadView'
import type {
  ForumThread,
  ThreadsShowProps,
  ThreadViewerState,
} from '@/components/forum/types'
import { PAGE_GONE_EVENT } from '@/inertia/page-load-fallback'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'

jest.mock('@inertiajs/react', () => ({
  Link: (props: React.ComponentProps<'a'>) => <a {...props} />,
  router: { reload: jest.fn(), visit: jest.fn() },
}))
jest.mock('@/components/forum/post/Post', () => ({ Post: () => null }))
jest.mock('@/components/forum/thread/ThreadGlance', () => ({
  ThreadGlance: () => null,
}))
jest.mock('@/components/forum/thread/ThreadHeader', () => ({
  ThreadHeader: () => null,
}))
jest.mock('@/components/forum/thread/ReadingTracker', () => ({
  ReadingTracker: () => null,
}))
jest.mock('@/components/forum/thread/ThreadViewBeacon', () => ({
  ThreadViewBeacon: () => null,
}))
jest.mock('@/components/forum/common/Pagination', () => ({
  Pagination: () => null,
}))
jest.mock('@/components/forum/thread/QuoteSelection', () => ({
  QuoteSelection: () => null,
}))
let mockViewer: { handle: string; isOnboarded: boolean } | null = {
  handle: 'iHiD',
  isOnboarded: true,
}
jest.mock('@/hooks/forum/use-viewer', () => ({
  useViewer: () => mockViewer,
}))

const thread = {
  id: 7,
  slug: 'stuck',
  title: 'Stuck',
  isLocked: true,
  category: { path: 'programming' },
} as ForumThread

const viewerState = (canReply: boolean) => ({ canReply } as ThreadViewerState)

function renderThread(canReply: boolean | null) {
  const props = {
    thread,
    posts: { results: [], meta: { currentPage: 1, totalPages: 1 } },
    viewerState: canReply === null ? null : viewerState(canReply),
    moderation: null,
  } as unknown as ThreadsShowProps
  render(<ThreadView {...props} />)
}

describe('ThreadView in a locked thread', () => {
  beforeEach(() => {
    mockViewer = { handle: 'iHiD', isOnboarded: true }
  })
  afterEach(() => useReplyDock.getState().close())

  it('tells a student it is locked, with no way to reply', () => {
    renderThread(false)

    expect(screen.getByText('This thread is locked')).toBeInTheDocument()
    expect(screen.queryByText('Reply to this thread')).toBeNull()
  })

  it('gives a signed-out visitor no way to reply to a locked thread', () => {
    mockViewer = null
    renderThread(null)

    expect(screen.queryByText('Reply to this thread')).toBeNull()
  })

  it('links a signed-out visitor to the reply page in an open thread', () => {
    mockViewer = null
    const props = {
      thread: { ...thread, isLocked: false },
      posts: { results: [], meta: { currentPage: 1, totalPages: 1 } },
      viewerState: null,
      moderation: null,
    } as unknown as ThreadsShowProps
    render(<ThreadView {...props} />)

    expect(screen.getByText('Reply to this thread')).toHaveAttribute(
      'href',
      expect.stringContaining('/forum/t/stuck/7/reply')
    )
  })

  it('tells a moderator it is locked, and keeps their Reply', () => {
    renderThread(true)

    expect(
      screen.getByText(
        'This thread is locked. Only moderators can reply to it.'
      )
    ).toBeInTheDocument()
    expect(screen.getByText('Reply to this thread')).toBeInTheDocument()
  })

  it("closes a student's reply dock for the thread", () => {
    useReplyDock.setState({ target: { thread }, draft: null })

    renderThread(false)

    expect(useReplyDock.getState().target).toBeNull()
  })

  it("keeps a moderator's reply dock open", () => {
    useReplyDock.setState({ target: { thread }, draft: null })

    renderThread(true)

    expect(useReplyDock.getState().target).not.toBeNull()
  })
})

describe('ThreadView when the thread has gone', () => {
  afterEach(() => useReplyDock.getState().close())

  it('says so and stays, keeping what the viewer is writing', () => {
    renderThread(true)
    useReplyDock.setState({ target: { thread }, draft: null })

    act(() => {
      document.dispatchEvent(new CustomEvent(PAGE_GONE_EVENT))
    })

    expect(screen.getByText('This thread has been deleted')).toBeInTheDocument()
    expect(router.visit).not.toHaveBeenCalled()
    expect(useReplyDock.getState().target).not.toBeNull()
    // The dock can't post to it.
    expect(useReplyDock.getState().goneThreadId).toBe(thread.id)
    expect(screen.getByText(/still in the reply box/)).toBeInTheDocument()
  })

  it('says so when the viewer is only reading', () => {
    renderThread(true)
    act(() => {
      document.dispatchEvent(new CustomEvent(PAGE_GONE_EVENT))
    })

    expect(screen.getByText('This thread has been deleted')).toBeInTheDocument()
    expect(screen.queryByText(/reply box/)).toBeNull()
  })

  it('goes to its category, or closes the dialog', () => {
    renderThread(true)
    act(() => {
      document.dispatchEvent(new CustomEvent(PAGE_GONE_EVENT))
    })

    fireEvent.click(screen.getByText(/^Back to/))
    expect(router.visit).toHaveBeenCalledWith('/forum/programming')

    fireEvent.click(screen.getByText('Close'))
    expect(screen.queryByText('This thread has been deleted')).toBeNull()
  })
})
