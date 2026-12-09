import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
import { UnwatchModal } from '@/components/forum/thread/UnwatchModal'
import type { ThreadUnwatch } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import {
  unwatchCategoryWithToken,
  unwatchThreadWithToken,
} from '@/utils/forum/api'

const mockThreadPage = { watchChanged: jest.fn() }
jest.mock('@inertiajs/react', () => ({ router: { replace: jest.fn() } }))
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/inertia/useHydrated', () => ({ useHydrated: () => true }))
jest.mock('@/utils/forum/api', () => ({
  unwatchThreadWithToken: jest.fn(),
  unwatchCategoryWithToken: jest.fn(),
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
jest.mock('react-hot-toast', () => ({ error: jest.fn(), success: jest.fn() }))

const valid = (extra: Partial<ThreadUnwatch> = {}) =>
  ({
    isValid: true,
    token: 'tok',
    category: null,
    isViewer: false,
    ...extra,
  } as ThreadUnwatch)

// The URL the token is taken out of, and the props the page is left with.
const replaced = () => {
  const call = (router.replace as jest.Mock).mock.calls[0][0]
  return { url: call.url, props: call.props({ unwatch: valid(), other: 1 }) }
}

describe('UnwatchModal', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    window.history.replaceState({}, '', '/forum/t/hello/7?unwatch=tok&page=2')
    ;(useViewer as jest.Mock).mockReturnValue(null)
    ;(unwatchThreadWithToken as jest.Mock).mockResolvedValue({
      isWatching: false,
      watchersCount: 3,
    })
  })

  it('asks first, then mutes the thread and takes the token out of the URL', async () => {
    render(<UnwatchModal threadId={7} unwatch={valid()} />)

    expect(
      screen.getByRole('heading', { name: 'Stop emails about this thread?' })
    ).toBeInTheDocument()
    expect(unwatchThreadWithToken).not.toHaveBeenCalled()

    fireEvent.click(screen.getByRole('button', { name: 'Unwatch' }))

    await waitFor(() =>
      expect(toast.success).toHaveBeenCalledWith(
        "You won't get any more emails about this thread."
      )
    )
    expect(unwatchThreadWithToken).toHaveBeenCalledWith(7, 'tok')
    expect(unwatchCategoryWithToken).not.toHaveBeenCalled()
    expect(mockThreadPage.watchChanged).toHaveBeenCalledWith(7, {
      isWatching: false,
      watchersCount: 3,
    })
    expect(replaced()).toEqual({
      url: '/forum/t/hello/7?page=2',
      props: { unwatch: null, other: 1 },
    })
  })

  it('offers to stop watching the category for an email about a new thread', async () => {
    const category = { id: 'programming', name: 'Programming' }
    render(<UnwatchModal threadId={7} unwatch={valid({ category })} />)

    expect(
      screen.getByRole('heading', {
        name: 'Stop emails about new threads in “Programming”?',
      })
    ).toBeInTheDocument()

    fireEvent.click(screen.getByRole('button', { name: 'Unwatch' }))

    await waitFor(() =>
      expect(toast.success).toHaveBeenCalledWith(
        "You won't get any more emails about new threads in “Programming”."
      )
    )
    expect(unwatchCategoryWithToken).toHaveBeenCalledWith('programming', 'tok')
    expect(unwatchThreadWithToken).not.toHaveBeenCalled()
    expect(mockThreadPage.watchChanged).not.toHaveBeenCalled()
  })

  it('leaves the watch button of someone else who is signed in', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'bob' })
    render(<UnwatchModal threadId={7} unwatch={valid()} />)

    fireEvent.click(screen.getByRole('button', { name: 'Unwatch' }))

    await waitFor(() => expect(toast.success).toHaveBeenCalled())
    expect(mockThreadPage.watchChanged).not.toHaveBeenCalled()
  })

  it('changes nothing on Keep watching', () => {
    render(<UnwatchModal threadId={7} unwatch={valid()} />)

    fireEvent.click(screen.getByRole('button', { name: 'Keep watching' }))

    expect(unwatchThreadWithToken).not.toHaveBeenCalled()
    expect(replaced().url).toBe('/forum/t/hello/7?page=2')
  })

  it('says a bad link is not valid, and opens nothing', () => {
    render(<UnwatchModal threadId={7} unwatch={{ isValid: false }} />)

    expect(toast.error).toHaveBeenCalledWith(
      "This unwatch link has expired or isn't valid."
    )
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(replaced().props.unwatch).toBeNull()
  })
})
