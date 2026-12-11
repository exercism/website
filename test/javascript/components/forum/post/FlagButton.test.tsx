import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { FlagButton } from '@/components/forum/post/FlagButton'
import type { ForumPost } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { ForumRequestError, reportPost } from '@/utils/forum/api'
import { goToSignIn } from '@/utils/forum/sign-in'

const mockThreadPage = { postReported: jest.fn() }
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/utils/forum/api', () => ({
  ForumRequestError: jest.requireActual('@/utils/forum/errors')
    .ForumRequestError,
  reportPost: jest.fn(),
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
jest.mock('@/utils/forum/sign-in', () => ({ goToSignIn: jest.fn() }))

const post = {
  id: 200,
  number: 5,
  author: { handle: 'alice' },
  contentHtml: '<p>Buy my book</p>',
  createdAt: '2026-12-01T09:00:00Z',
} as ForumPost

const flag = () => screen.getByRole('button', { name: 'Flag for a moderator' })
const send = () => screen.getByRole('button', { name: 'Flag post' })

describe('FlagButton', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    ;(useViewer as jest.Mock).mockReturnValue({ handle: 'iHiD' })
  })

  it('asks what is wrong, then sends it to the moderators', async () => {
    const reported = { ...post, isBeingChecked: true }
    ;(reportPost as jest.Mock).mockResolvedValue(reported)
    render(<FlagButton post={post} isReported={false} />)

    fireEvent.click(flag())
    expect(reportPost).not.toHaveBeenCalled()
    // The dialog doesn't repeat the post.
    expect(screen.queryByText('Buy my book')).toBeNull()
    expect(send()).toHaveAttribute('aria-disabled', 'true')

    // Sending it too early says what's missing, and sends nothing.
    fireEvent.click(send())
    expect(
      screen.getByText(
        "Tell us what's wrong with this post by selecting an option from the list above."
      )
    ).toBeInTheDocument()
    expect(reportPost).not.toHaveBeenCalled()

    fireEvent.click(screen.getByLabelText('Spam or advertising'))
    fireEvent.change(screen.getByLabelText('More info (optional)'), {
      target: { value: 'The third time today' },
    })
    fireEvent.click(send())

    await waitFor(() =>
      expect(mockThreadPage.postReported).toHaveBeenCalledWith(reported)
    )
    expect(reportPost).toHaveBeenCalledWith(
      200,
      'Spam or advertising: The third time today'
    )
    expect(screen.queryByRole('dialog')).toBeNull()
  })

  it('needs more info for something else', () => {
    render(<FlagButton post={post} isReported={false} />)
    fireEvent.click(flag())
    fireEvent.click(screen.getByLabelText('Something else'))
    expect(send()).toHaveAttribute('aria-disabled', 'true')
    fireEvent.click(send())
    expect(
      screen.getByText("Tell the moderators what's wrong with it.")
    ).toBeInTheDocument()
    expect(reportPost).not.toHaveBeenCalled()

    fireEvent.change(screen.getByLabelText('More info'), {
      target: { value: 'It is a copy of my post' },
    })

    expect(send()).toHaveAttribute('aria-disabled', 'false')
    expect(
      screen.queryByText("Tell the moderators what's wrong with it.")
    ).toBeNull()
  })

  it('keeps the modal open and says why when moderation refuses', async () => {
    ;(reportPost as jest.Mock).mockRejectedValue(
      new (ForumRequestError as unknown as new (m: string) => Error)(
        'You have reached the limit'
      )
    )
    render(<FlagButton post={post} isReported={false} />)
    fireEvent.click(flag())
    fireEvent.click(screen.getByLabelText('Spam or advertising'))
    fireEvent.click(send())

    expect(await screen.findByRole('alert')).toHaveTextContent(
      'You have reached the limit'
    )
    expect(mockThreadPage.postReported).not.toHaveBeenCalled()
  })

  it('does nothing once the post is flagged', () => {
    render(<FlagButton post={post} isReported />)

    fireEvent.click(flag())

    expect(screen.queryByText('Flag this post?')).toBeNull()
  })

  it('sends a signed-out visitor to sign in', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    render(<FlagButton post={post} isReported={false} />)

    fireEvent.click(flag())

    expect(goToSignIn).toHaveBeenCalled()
  })
})
