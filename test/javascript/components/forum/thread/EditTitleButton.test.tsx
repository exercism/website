import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import toast from 'react-hot-toast'
import { EditTitleButton } from '@/components/forum/thread/EditTitleButton'
import { updateThreadTitle } from '@/utils/forum/api'
import type { ForumThread } from '@/components/forum/types'

const mockThreadPage = { threadChanged: jest.fn() }
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('@/utils/forum/api', () => ({
  ForumRequestError: jest.requireActual('@/utils/forum/errors')
    .ForumRequestError,
  updateThreadTitle: jest.fn(),
}))
jest.mock('react-hot-toast', () => ({
  __esModule: true,
  default: { error: jest.fn(), success: jest.fn() },
}))

const thread = { id: 71, slug: 'old', title: 'An old title' } as ForumThread

describe('EditTitleButton', () => {
  beforeEach(() => jest.clearAllMocks())

  it('saves the new title and updates the page', async () => {
    const changed = { ...thread, title: 'A new title' }
    ;(updateThreadTitle as jest.Mock).mockResolvedValue({ thread: changed })
    render(<EditTitleButton thread={thread} />)

    await userEvent.click(screen.getByRole('button', { name: 'Edit title' }))
    const input = screen.getByRole('textbox', { name: 'Title' })
    expect(input).toHaveValue('An old title')
    await waitFor(() => expect(input).toHaveFocus())
    await userEvent.clear(input)
    await userEvent.type(input, ' A new title {enter}')

    expect(updateThreadTitle).toHaveBeenCalledWith(71, 'A new title')
    await waitFor(() =>
      expect(mockThreadPage.threadChanged).toHaveBeenCalledWith(changed)
    )
    expect(toast.success).toHaveBeenCalledWith('Title saved.')
  })

  it("can't save a title shorter than 5 characters", async () => {
    render(<EditTitleButton thread={thread} />)

    await userEvent.click(screen.getByRole('button', { name: 'Edit title' }))
    const input = screen.getByRole('textbox', { name: 'Title' })
    await waitFor(() => expect(input).toHaveFocus())
    await userEvent.clear(input)
    await userEvent.type(input, 'Hi')

    expect(screen.getByRole('button', { name: 'Save' })).toBeDisabled()
    expect(screen.getByRole('alert')).toHaveTextContent(
      'Give your thread a title of at least 5 characters.'
    )
    expect(input).toHaveAttribute('aria-invalid', 'true')
  })
})
