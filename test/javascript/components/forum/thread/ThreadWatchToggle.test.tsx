import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import toast from 'react-hot-toast'
import { ThreadWatchToggle } from '@/components/forum/thread/ThreadWatchToggle'
import { useViewer } from '@/hooks/forum/use-viewer'
import { unwatchThread, watchThread } from '@/utils/forum/api'
import { goToSignIn } from '@/utils/forum/sign-in'

const mockPageUpdates = { watchChanged: jest.fn() }

jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockPageUpdates,
}))
jest.mock('@/utils/forum/api', () => ({
  watchThread: jest.fn(),
  unwatchThread: jest.fn(),
}))
jest.mock('@/utils/forum/sign-in', () => ({ goToSignIn: jest.fn() }))
jest.mock('react-hot-toast', () => ({ error: jest.fn(), success: jest.fn() }))

describe('ThreadWatchToggle', () => {
  beforeEach(() => jest.clearAllMocks())

  it('unwatches with the API and updates the page', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(unwatchThread as jest.Mock).mockResolvedValue({
      isWatching: false,
      watchersCount: 2,
    })
    render(<ThreadWatchToggle threadId={7} isWatching />)

    expect(screen.getByRole('button')).toHaveAttribute('aria-pressed', 'true')

    fireEvent.click(screen.getByRole('button', { name: 'Watch this thread' }))

    await waitFor(() =>
      expect(mockPageUpdates.watchChanged).toHaveBeenCalledWith(7, {
        isWatching: false,
        watchersCount: 2,
      })
    )
    expect(toast.success).toHaveBeenCalledWith('No longer watching')
  })

  it('says in a toast that the thread is watched', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(watchThread as jest.Mock).mockResolvedValue({
      isWatching: true,
      watchersCount: 3,
    })
    render(<ThreadWatchToggle threadId={7} isWatching={false} />)

    fireEvent.click(screen.getByRole('button'))

    await waitFor(() =>
      expect(toast.success).toHaveBeenCalledWith('Watching thread')
    )
  })

  it('sends a signed-out visitor to sign in', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    render(<ThreadWatchToggle threadId={7} isWatching={false} />)

    fireEvent.click(screen.getByRole('button', { name: 'Watch this thread' }))

    expect(goToSignIn).toHaveBeenCalled()
  })
})
