import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { NewThreadLink } from '@/components/forum/layout/NewThreadLink'
import { openNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { useViewer } from '@/hooks/forum/use-viewer'

jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/hooks/forum/use-new-thread-modal', () => ({
  openNewThreadModal: jest.fn(),
}))

const mockUseViewer = useViewer as jest.MockedFunction<typeof useViewer>

describe('NewThreadLink', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    mockUseViewer.mockReturnValue({ handle: 'iHiD', is_onboarded: true })
  })

  it('opens the composer on a plain click', () => {
    render(<NewThreadLink categoryId={3} />)

    const followed = fireEvent.click(screen.getByRole('link'))

    expect(followed).toBe(false)
    expect(openNewThreadModal).toHaveBeenCalledWith(3)
  })

  it('follows the link to the page on a middle click', () => {
    render(<NewThreadLink categoryId={3} />)

    const followed = fireEvent.click(screen.getByRole('link'), { button: 1 })

    expect(followed).toBe(true)
    expect(screen.getByRole('link')).toHaveAttribute(
      'href',
      '/forum/new?category=3'
    )
    expect(openNewThreadModal).not.toHaveBeenCalled()
  })

  it('follows the link for a signed-out visitor', () => {
    mockUseViewer.mockReturnValue(null)
    render(<NewThreadLink />)

    const followed = fireEvent.click(screen.getByRole('link'))

    expect(followed).toBe(true)
    expect(screen.getByRole('link')).toHaveAttribute('href', '/forum/new')
  })
})
