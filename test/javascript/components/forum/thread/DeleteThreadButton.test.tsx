import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import toast from 'react-hot-toast'
import { DeleteThreadButton } from '@/components/forum/thread/DeleteThreadButton'
import { deleteThread } from '@/utils/forum/api'
import type { ForumThread } from '@/components/forum/types'

const mockThreadPage = { threadDeleted: jest.fn() }
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('@/utils/forum/api', () => ({
  ForumRequestError: jest.requireActual('@/utils/forum/errors')
    .ForumRequestError,
  deleteThread: jest.fn(),
}))
jest.mock('react-hot-toast', () => ({
  __esModule: true,
  default: { error: jest.fn(), success: jest.fn() },
}))

const thread = { id: 71, slug: 'welcome', postsCount: 3 } as ForumThread

describe('DeleteThreadButton', () => {
  beforeEach(() => jest.clearAllMocks())

  it('says the replies go too, and deletes the thread once confirmed', async () => {
    ;(deleteThread as jest.Mock).mockResolvedValue({ thread })
    render(
      <DeleteThreadButton thread={thread} className="">
        Delete thread
      </DeleteThreadButton>
    )

    await userEvent.click(screen.getByRole('button', { name: 'Delete thread' }))
    expect(deleteThread).not.toHaveBeenCalled()
    expect(
      screen.getByText(/All of its replies will be deleted too/)
    ).toBeInTheDocument()
    await userEvent.click(
      screen.getByRole('button', { name: 'Delete thread and replies' })
    )

    expect(deleteThread).toHaveBeenCalledWith(71)
    await waitFor(() =>
      expect(mockThreadPage.threadDeleted).toHaveBeenCalledWith(thread)
    )
    expect(toast.success).toHaveBeenCalledWith('Thread deleted.')
  })
})
