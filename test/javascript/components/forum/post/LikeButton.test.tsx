import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import toast from 'react-hot-toast'
import { LikeButton } from '@/components/forum/post/LikeButton'
import type { ForumPost } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { likePost, unlikePost } from '@/utils/forum/api'
import { ForumRequestError } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'

jest.mock('react-hot-toast', () => ({
  __esModule: true,
  default: { error: jest.fn() },
}))
const mockThreadPage = { likeChanged: jest.fn() }
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/utils/forum/api', () => ({
  likePost: jest.fn(),
  unlikePost: jest.fn(),
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))

const mockUseViewer = useViewer as jest.MockedFunction<typeof useViewer>
const mockLikePost = likePost as jest.MockedFunction<typeof likePost>
const mockUnlikePost = unlikePost as jest.MockedFunction<typeof unlikePost>

function postBy(handle: string): ForumPost {
  return { id: 200, number: 5, author: { handle }, likesCount: 2 } as ForumPost
}

const likeButton = () => screen.getByRole('button', { name: 'Like this post' })

describe('LikeButton', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    mockUseViewer.mockReturnValue({
      handle: 'iHiD',
      isOnboarded: true,
      isModerator: false,
    })
  })

  it("shows the count without a button on the user's own post", () => {
    render(<LikeButton post={postBy('ihid')} isLiked={false} />)

    expect(screen.queryByRole('button')).not.toBeInTheDocument()
    expect(screen.getByLabelText('2 likes')).toBeInTheDocument()
  })

  it('shows the count without a button when countOnly', () => {
    render(<LikeButton post={postBy('alice')} isLiked={false} countOnly />)

    expect(screen.queryByRole('button')).not.toBeInTheDocument()
    expect(screen.getByLabelText('2 likes')).toBeInTheDocument()
  })

  it('likes the post at once, then shows the count from the server', async () => {
    mockLikePost.mockResolvedValue(7)
    render(<LikeButton post={postBy('alice')} isLiked={false} />)

    fireEvent.click(likeButton())

    const button = screen.getByRole('button', { name: 'Unlike this post' })
    expect(button).toHaveTextContent('3')
    await waitFor(() => expect(button).toHaveTextContent('7'))
    expect(
      mockThreadPage.likeChanged.mock.calls.map(([, ...change]) => change)
    ).toEqual([
      [true, 3],
      [true, 7],
    ])
  })

  it('unlikes a liked post', async () => {
    mockUnlikePost.mockResolvedValue(1)
    render(<LikeButton post={postBy('alice')} isLiked />)

    fireEvent.click(screen.getByRole('button', { name: 'Unlike this post' }))

    await waitFor(() => expect(mockUnlikePost).toHaveBeenCalledWith(200))
    expect(likeButton()).toHaveTextContent('1')
  })

  it('rolls back and shows a toast when the like fails', async () => {
    mockLikePost.mockRejectedValue({ status: 403 })
    render(<LikeButton post={postBy('alice')} isLiked={false} />)

    fireEvent.click(likeButton())
    await waitFor(() =>
      expect(toast.error).toHaveBeenCalledWith(
        "We couldn't save your like. Please try again."
      )
    )

    expect(likeButton()).toHaveTextContent('2')
    expect(mockThreadPage.likeChanged).toHaveBeenLastCalledWith(
      expect.anything(),
      false,
      2
    )
  })

  it("shows the server's reason for a refused like, without reporting it", async () => {
    mockLikePost.mockRejectedValue(new ForumRequestError('Slow down'))
    render(<LikeButton post={postBy('alice')} isLiked={false} />)

    fireEvent.click(likeButton())
    await waitFor(() => expect(toast.error).toHaveBeenCalledWith('Slow down'))

    expect(reportError).not.toHaveBeenCalled()
  })

  it('reports a failure that has no reason to show', async () => {
    const failure = new Error('network')
    mockLikePost.mockRejectedValue(failure)
    render(<LikeButton post={postBy('alice')} isLiked={false} />)

    fireEvent.click(likeButton())
    await waitFor(() => expect(reportError).toHaveBeenCalledWith(failure))
  })

  it('shows a signed-out visitor the count as plain text', () => {
    mockUseViewer.mockReturnValue(null)
    render(<LikeButton post={postBy('alice')} isLiked={false} />)

    expect(screen.queryByRole('button')).not.toBeInTheDocument()
    expect(screen.getByLabelText('2 likes')).toHaveTextContent('2')
  })

  it('shows a signed-out visitor nothing when there are no likes', () => {
    mockUseViewer.mockReturnValue(null)
    const { container } = render(
      <LikeButton
        post={{ ...postBy('alice'), likesCount: 0 }}
        isLiked={false}
      />
    )

    expect(container).toBeEmptyDOMElement()
  })
})
