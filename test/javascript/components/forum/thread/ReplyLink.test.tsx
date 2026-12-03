import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { ReplyLink } from '@/components/forum/thread/ReplyLink'
import { openReplyDock } from '@/hooks/forum/use-reply-dock'
import { useViewer } from '@/hooks/forum/use-viewer'

jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/hooks/forum/use-reply-dock', () => ({ openReplyDock: jest.fn() }))

const mockUseViewer = useViewer as jest.MockedFunction<typeof useViewer>

const target = {
  thread: { id: 71, slug: 'welcome', title: 'Welcome' },
  replyTo: { id: 9, number: 6, handle: 'alice' },
}

describe('ReplyLink', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    mockUseViewer.mockReturnValue({
      handle: 'iHiD',
      isOnboarded: true,
      isModerator: false,
    })
  })

  it('links to the standalone reply page', () => {
    render(<ReplyLink target={target}>Reply</ReplyLink>)

    expect(screen.getByRole('link', { name: 'Reply' })).toHaveAttribute(
      'href',
      '/forum/t/welcome/71/reply?to=6'
    )
  })

  it('opens the dock on a plain click', () => {
    render(<ReplyLink target={target}>Reply</ReplyLink>)

    const followed = fireEvent.click(screen.getByRole('link'))

    expect(followed).toBe(false)
    expect(openReplyDock).toHaveBeenCalledWith(target)
  })

  it.each([
    { metaKey: true },
    { ctrlKey: true },
    { shiftKey: true },
    { button: 1 },
  ])('follows the link for %o', (modifiers) => {
    render(<ReplyLink target={target}>Reply</ReplyLink>)

    const followed = fireEvent.click(screen.getByRole('link'), modifiers)

    expect(followed).toBe(true)
    expect(openReplyDock).not.toHaveBeenCalled()
  })

  it.each([null, { handle: 'new', isOnboarded: false, isModerator: false }])(
    "follows the link for a visitor who can't post (%o)",
    (viewer) => {
      mockUseViewer.mockReturnValue(viewer)
      render(<ReplyLink target={target}>Reply</ReplyLink>)

      const followed = fireEvent.click(screen.getByRole('link'))

      expect(followed).toBe(true)
      expect(openReplyDock).not.toHaveBeenCalled()
    }
  )
})
