import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { WatchToggle } from '@/components/forum/thread/WatchToggle'
import { useViewer } from '@/hooks/forum/use-viewer'
import { unwatchThread } from '@/utils/forum/api'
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

describe('WatchToggle', () => {
  beforeEach(() => jest.clearAllMocks())

  it('unwatches with the API and updates the page', async () => {
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
    ;(unwatchThread as jest.Mock).mockResolvedValue(false)
    render(<WatchToggle threadId={7} isWatching />)

    expect(screen.getByRole('switch')).toBeChecked()
    expect(
      screen.getByText("You'll be told about new replies.")
    ).toBeInTheDocument()

    fireEvent.click(screen.getByRole('switch', { name: 'Watch this thread' }))

    await waitFor(() =>
      expect(mockPageUpdates.watchChanged).toHaveBeenCalledWith(7, false)
    )
  })

  it('sends a signed-out visitor to sign in', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    render(<WatchToggle threadId={7} isWatching={false} />)

    fireEvent.click(screen.getByRole('switch', { name: 'Watch this thread' }))

    expect(goToSignIn).toHaveBeenCalled()
  })
})
