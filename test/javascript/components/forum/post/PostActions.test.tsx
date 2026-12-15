import React from 'react'
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react'
import toast from 'react-hot-toast'
import { AnswerTag } from '@/components/forum/post/AnswerTag'
import { PostActions } from '@/components/forum/post/PostActions'
import { deletePost, markResolution, unmarkResolution } from '@/utils/forum/api'
import { openReplyDock } from '@/hooks/forum/use-reply-dock'
import { copyToClipboard } from '@/utils/copyToClipboard'
import { useViewer } from '@/hooks/forum/use-viewer'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'

const mockThreadPage = {
  postAdded: jest.fn(),
  postChanged: jest.fn(),
  postDeleted: jest.fn(),
  resolutionChanged: jest.fn(),
  threadDeleted: jest.fn(),
}
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('@/utils/forum/api', () => ({
  ForumRequestError: jest.requireActual('@/utils/forum/errors')
    .ForumRequestError,
  markResolution: jest.fn(),
  unmarkResolution: jest.fn(),
  deletePost: jest.fn(),
}))
jest.mock('react-hot-toast', () => ({
  __esModule: true,
  default: { error: jest.fn(), success: jest.fn() },
}))
jest.mock('@/utils/copyToClipboard', () => ({
  copyToClipboard: jest.fn(async () => true),
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
jest.mock('@/hooks/forum/use-reply-dock', () => ({ openReplyDock: jest.fn() }))
jest.mock('@/components/forum/composer/MarkdownEditor', () => ({
  preloadMarkdownEditor: jest.fn(),
}))
jest.mock('@/components/forum/post/FlagButton', () => ({
  FlagButton: ({ isReported }: { isReported: boolean }) => (
    <button data-testid="flag">{isReported ? 'Flagged' : 'Flag'}</button>
  ),
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/components/forum/post/LikeButton', () => ({
  LikeButton: () => <span data-testid="like" />,
}))
jest.mock('@/components/forum/post/ReplyLink', () => ({
  ReplyLink: ({ children }: { children: React.ReactNode }) => (
    <a href="/reply">{children}</a>
  ),
}))

const thread = {
  id: 71,
  slug: 'welcome',
  title: 'Welcome',
  titleHtml: 'Welcome',
  isLocked: false,
  postsCount: 5,
} as ForumThread
const post = {
  id: 200,
  number: 5,
  author: { handle: 'alice' },
  contentHtml: '<p>The text of the post</p>',
  createdAt: '2026-12-01T09:00:00Z',
  isResolution: false,
} as ForumPost
const viewerState: ThreadViewerState = {
  likedPostIds: [],
  editablePostIds: [200],
  deletablePostIds: [],
  deletingOpeningPostDeletesThread: true,
  canDeleteThread: false,
  canEditTitle: false,
  canMarkResolution: true,
  canReply: true,
  isWatching: false,
  canReport: true,
  reportedPostIds: [],
}

const mockUseViewer = useViewer as jest.MockedFunction<typeof useViewer>
const flagButton = () => screen.queryByRole('button', { name: /^Flag/ })

describe('PostActions', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    mockUseViewer.mockReturnValue({
      handle: 'iHiD',
      isOnboarded: true,
      isModerator: false,
    })
  })

  it('has a Flag button for a user who can report', () => {
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    expect(flagButton()).toHaveTextContent('Flag')
  })

  it('shows that the user has flagged the post', () => {
    render(
      <PostActions
        post={post}
        thread={thread}
        viewerState={{ ...viewerState, reportedPostIds: [200] }}
      />
    )

    expect(flagButton()).toHaveTextContent('Flagged')
  })

  it('has no Flag button for a user who can not report', () => {
    render(
      <PostActions
        post={post}
        thread={thread}
        viewerState={{ ...viewerState, canReport: false }}
      />
    )

    expect(flagButton()).toBeNull()
  })

  it('has no Flag button on your own post', () => {
    mockUseViewer.mockReturnValue({
      handle: 'Alice',
      isOnboarded: true,
      isModerator: false,
    })
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    expect(flagButton()).toBeNull()
  })

  it('has no Flag button for a signed-out visitor', () => {
    mockUseViewer.mockReturnValue(null)
    render(<PostActions post={post} thread={thread} viewerState={null} />)

    expect(flagButton()).toBeNull()
  })

  it('marks a post as the resolution and updates the page', async () => {
    const result = { thread, posts: [post] }
    ;(markResolution as jest.Mock).mockResolvedValue(result)
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    fireEvent.click(
      screen.getByRole('button', { name: 'Mark as the resolution' })
    )

    expect(markResolution).toHaveBeenCalledWith(71, 200)
    await waitFor(() =>
      expect(mockThreadPage.resolutionChanged).toHaveBeenCalledWith(result)
    )
  })

  it('unmarks the resolution from its tag and updates the page', async () => {
    const result = { thread, posts: [post] }
    ;(unmarkResolution as jest.Mock).mockResolvedValue(result)
    render(
      <AnswerTag
        post={{ ...post, isResolution: true }}
        thread={thread}
        canUnmark
        justMarked={false}
      />
    )

    fireEvent.click(
      screen.getByRole('button', { name: /Unmark as the resolution/ })
    )

    expect(unmarkResolution).toHaveBeenCalledWith(71)
    await waitFor(() =>
      expect(mockThreadPage.resolutionChanged).toHaveBeenCalledWith(result)
    )
  })

  it('has no tick on the resolution itself', () => {
    render(
      <PostActions
        post={{ ...post, isResolution: true }}
        thread={thread}
        viewerState={viewerState}
      />
    )

    expect(
      screen.queryByRole('button', { name: /as the resolution/ })
    ).not.toBeInTheDocument()
  })

  it('edits in the dock', () => {
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Edit' }))

    expect(openReplyDock).toHaveBeenCalledWith(
      expect.objectContaining({
        edit: {
          id: post.id,
          number: post.number,
          initialMarkdown: post.contentMarkdown,
        },
      })
    )
  })

  it("leaves out what a visitor can't do", () => {
    render(<PostActions post={post} thread={thread} viewerState={null} />)

    expect(
      screen.getAllByRole('button').filter((button) => !button.dataset.testid)
    ).toEqual([
      screen.getByRole('button', { name: 'Copy a link to this post' }),
    ])
    expect(screen.queryByRole('link', { name: 'Reply' })).toBeNull()
  })

  it('copies a link to the post and says so', async () => {
    render(<PostActions post={post} thread={thread} viewerState={null} />)

    fireEvent.click(
      screen.getByRole('button', { name: 'Copy a link to this post' })
    )

    expect(await screen.findByText('Link copied!')).toBeInTheDocument()
    expect(copyToClipboard).toHaveBeenCalledWith(
      'http://localhost/forum/t/welcome/71/5'
    )
  })

  it('says nothing when the link could not be copied', async () => {
    ;(copyToClipboard as jest.Mock).mockResolvedValueOnce(false)
    render(<PostActions post={post} thread={thread} viewerState={null} />)

    fireEvent.click(
      screen.getByRole('button', { name: 'Copy a link to this post' })
    )
    await act(() => (copyToClipboard as jest.Mock).mock.results[0].value)

    expect(copyToClipboard).toHaveBeenCalled()
    expect(screen.queryByText('Link copied!')).not.toBeInTheDocument()
  })

  it('has no reply link in a locked thread', () => {
    render(
      <PostActions
        post={post}
        thread={{ ...thread, isLocked: true }}
        viewerState={{ ...viewerState, canReply: false }}
      />
    )

    expect(screen.queryByRole('link')).not.toBeInTheDocument()
  })

  it('has a reply link in a locked thread for a moderator', () => {
    render(
      <PostActions
        post={post}
        thread={{ ...thread, isLocked: true }}
        viewerState={viewerState}
      />
    )

    expect(screen.getByRole('link', { name: /Reply/ })).toBeInTheDocument()
  })

  it('deletes a reply after confirming, and says so', async () => {
    const result = { post: null, thread, isThreadDeleted: false }
    ;(deletePost as jest.Mock).mockResolvedValue(result)
    render(
      <PostActions
        post={post}
        thread={thread}
        viewerState={{ ...viewerState, deletablePostIds: [200] }}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(deletePost).not.toHaveBeenCalled()
    expect(screen.getByText('The text of the post')).toBeInTheDocument()
    expect(
      screen.getByText(
        'This will remove the post from the thread. It cannot be undone.'
      )
    ).toBeInTheDocument()
    fireEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(deletePost).toHaveBeenCalledWith(200)
    await waitFor(() =>
      expect(mockThreadPage.postDeleted).toHaveBeenCalledWith(200, result)
    )
    expect(toast.success).toHaveBeenCalledWith('Post deleted.')
  })

  it('deletes the thread from its opening post when it has no replies', async () => {
    mockUseViewer.mockReturnValue({
      handle: 'alice',
    } as ReturnType<typeof useViewer>)
    const lonely = { ...thread, postsCount: 1 }
    const result = { post: null, thread: lonely, isThreadDeleted: true }
    ;(deletePost as jest.Mock).mockResolvedValue(result)
    render(
      <PostActions
        post={{ ...post, number: 1 }}
        thread={lonely}
        viewerState={{ ...viewerState, deletablePostIds: [200] }}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Delete' }))
    fireEvent.click(screen.getByRole('button', { name: 'Delete thread' }))

    expect(deletePost).toHaveBeenCalledWith(200)
    await waitFor(() =>
      expect(mockThreadPage.postDeleted).toHaveBeenCalledWith(200, result)
    )
    expect(toast.success).toHaveBeenCalledWith('Thread deleted.')
  })

  it('tells the author the replies stay when deleting their opening post keeps the thread', () => {
    mockUseViewer.mockReturnValue({
      handle: 'alice',
    } as ReturnType<typeof useViewer>)
    render(
      <PostActions
        post={{ ...post, number: 1 }}
        thread={thread}
        viewerState={{
          ...viewerState,
          deletablePostIds: [200],
          deletingOpeningPostDeletesThread: false,
        }}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Delete' }))

    expect(
      screen.getByRole('button', { name: 'Delete post' })
    ).toBeInTheDocument()
    expect(
      screen.getByText(/your post will say “This post has been deleted”/)
    ).toBeInTheDocument()
  })

  it('warns the author that deleting their opening post deletes all the replies too', () => {
    mockUseViewer.mockReturnValue({
      handle: 'alice',
    } as ReturnType<typeof useViewer>)
    render(
      <PostActions
        post={{ ...post, number: 1 }}
        thread={thread}
        viewerState={{ ...viewerState, deletablePostIds: [200] }}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Delete' }))

    expect(
      screen.getByRole('button', { name: 'Delete thread and replies' })
    ).toBeInTheDocument()
    expect(
      screen.getByText(/All of its replies will be deleted too/)
    ).toBeInTheDocument()
  })

  it("asks a moderator about deleting someone else's opening post, and says the thread stays", () => {
    mockUseViewer.mockReturnValue({
      handle: 'iHiD',
      isOnboarded: true,
      isModerator: true,
    })
    render(
      <PostActions
        post={{ ...post, number: 1 }}
        thread={thread}
        viewerState={{
          ...viewerState,
          deletablePostIds: [200],
          deletingOpeningPostDeletesThread: false,
        }}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Delete' }))

    expect(screen.getByText('Delete this post?')).toBeInTheDocument()
    expect(
      screen.getByText(/the post will say “This post has been deleted”/)
    ).toBeInTheDocument()
    expect(
      screen.getByRole('button', { name: 'Delete post' })
    ).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: /Delete thread/ })).toBeNull()
  })

  it("asks a moderator about deleting someone else's opening post, and says the thread goes with it when nobody else replied", () => {
    mockUseViewer.mockReturnValue({
      handle: 'iHiD',
      isOnboarded: true,
      isModerator: true,
    })
    render(
      <PostActions
        post={{ ...post, number: 1 }}
        thread={thread}
        viewerState={{ ...viewerState, deletablePostIds: [200] }}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Delete' }))

    expect(screen.getByText('Delete this post?')).toBeInTheDocument()
    expect(
      screen.getByText(/the thread will be deleted with it/)
    ).toBeInTheDocument()
    expect(
      screen.getByRole('button', { name: 'Delete post' })
    ).toBeInTheDocument()
  })

  it('has no Like on a post that others do not see yet', () => {
    const held = {
      ...post,
      moderation: { state: 'awaiting_check' },
    } as ForumPost
    const { unmount } = render(
      <PostActions post={held} thread={thread} viewerState={viewerState} />
    )

    expect(screen.queryByTestId('like')).not.toBeInTheDocument()
    unmount()

    const reported = {
      ...post,
      moderation: { state: 'reported' },
    } as ForumPost
    render(
      <PostActions post={reported} thread={thread} viewerState={viewerState} />
    )
    expect(screen.getByTestId('like')).toBeInTheDocument()
  })

  it('has no delete button on posts the viewer can not delete', () => {
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    expect(
      screen.queryByRole('button', { name: 'Delete' })
    ).not.toBeInTheDocument()
  })
})
