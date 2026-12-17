/* eslint-disable testing-library/no-container, testing-library/no-node-access, testing-library/prefer-presence-queries -- These tests check markup that has no accessible role, such as which links point to a profile and the anchor id of a post. */
import React from 'react'
import { act, render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import toast from 'react-hot-toast'
import { Post } from '@/components/forum/post/Post'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
  ForumViewer,
  ResolutionPostSummary,
  ThreadViewerState,
} from '@/components/forum/types'
import {
  approvePost,
  approveUser,
  decideOnReportedPost,
  deletePost,
  disableUser,
} from '@/utils/forum/api'
import { usePostSelection } from '@/hooks/forum/use-post-selection'

let mockViewer: Partial<ForumViewer> | null = null
const mockReload = jest.fn()

jest.mock('@inertiajs/react', () => ({
  Link: ({ only, ...props }: { only?: string[] }) => <a {...props} />,
  usePage: () => ({ props: { viewer: mockViewer } }),
  router: { reload: (...args: unknown[]) => mockReload(...args) },
}))
jest.mock('@/utils/forum/api', () => ({
  ...jest.requireActual('@/utils/forum/api'),
  approvePost: jest.fn(),
  approveUser: jest.fn(),
  decideOnReportedPost: jest.fn(),
  deletePost: jest.fn(),
  disableUser: jest.fn(),
}))
const mockThreadPage = { postDeleted: jest.fn(), threadDeleted: jest.fn() }
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockThreadPage,
}))
jest.mock('react-hot-toast', () => ({
  __esModule: true,
  default: { error: jest.fn(), success: jest.fn() },
}))
jest.mock('@/components/forum/post/PostActions', () => ({
  PostActions: () => <div data-testid="post-actions" />,
}))
jest.mock('@/components/forum/post/PostEditedNote', () => ({
  PostEditedNote: () => null,
}))
jest.mock('@/components/forum/post/MarkdownContent', () => ({
  MarkdownContent: () => null,
}))

const thread = { id: 71, slug: 'welcome', title: 'Welcome' } as ForumThread

function postBy(author: Partial<ForumUser>): ForumPost {
  const post: Partial<ForumPost> = {
    id: 1,
    number: 2,
    author: {
      handle: 'alice',
      avatarUrl: '/avatars/1/1',
      flairs: [],
      reputation: 16,
      profileUrl: null,
      ...author,
    },
    replyToPostNumber: null,
    contentHtml: '',
    createdAt: '2026-11-01T00:00:00Z',
    isResolution: false,
  }
  return post as ForumPost
}

describe('Post reply line', () => {
  it('links to the post replied to from the header, beside the time', () => {
    const { container } = render(
      <Post
        post={{ ...postBy({}), number: 5, replyToPostNumber: 3 }}
        thread={thread}
        viewerState={null}
        replyToHandle="bob"
      />
    )

    const link = screen.getByRole('link', { name: 'In response to bob' })
    expect(link).toHaveAttribute('href', expect.stringContaining('/3'))
    expect(container.querySelector('header')).toContainElement(link)
  })
})

describe('Post author', () => {
  it('shows the reputation and every flair beside their name', () => {
    render(
      <Post
        post={postBy({
          handle: 'iHiD',
          flairs: ['staff', 'top_oss_contributor', 'lifetime_insider'],
          reputation: 9800,
        })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByAltText('Reputation').parentElement).toHaveTextContent(
      '9.8k'
    )
    expect(
      screen.getAllByRole('img').map((img) => img.getAttribute('alt'))
    ).toEqual(
      expect.arrayContaining([
        'Exercism staff',
        'Top Contributor',
        'Lifetime Insider',
      ])
    )
    expect(screen.queryByText('Staff')).toBeNull()
  })

  it('shows no flair on the avatar', () => {
    const { container } = render(
      <Post
        post={postBy({ flairs: ['insider'] })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(container.querySelector('.c-avatar-flair')).toBeNull()
    expect(screen.getAllByAltText('Insider')).toHaveLength(1)
  })

  it('shows no chip for an author without a reputation', () => {
    render(
      <Post
        post={postBy({ handle: 'exercism-agent', reputation: null })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('exercism-agent')).toBeInTheDocument()
    expect(screen.queryByAltText('Reputation')).toBeNull()
  })

  it('shows no reputation for a deleted user', () => {
    render(
      <Post
        post={{ ...postBy({}), author: null }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('Deleted user')).toBeInTheDocument()
    expect(screen.queryByAltText('Reputation')).toBeNull()
  })

  it('links the name and avatar to the profile URL from the API', () => {
    const { container } = render(
      <Post
        post={postBy({
          handle: 'iHiD',
          profileUrl: 'https://exercism.org/profiles/iHiD',
        })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByRole('link', { name: 'iHiD' })).toHaveAttribute(
      'href',
      'https://exercism.org/profiles/iHiD'
    )
    expect(
      container.querySelectorAll('a[href="https://exercism.org/profiles/iHiD"]')
    ).toHaveLength(2)
  })

  it('shows the name as plain text for a user without a public profile', () => {
    const { container } = render(
      <Post
        post={postBy({ handle: 'alice' })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('alice').closest('a')).toBeNull()
    expect(container.querySelector('a[href*="profiles"]')).toBeNull()
  })
})

describe('Original post of a resolved thread', () => {
  const original = { ...postBy({}), number: 1 }
  const solved = (resolutionPost: Partial<ResolutionPostSummary>) =>
    ({
      ...thread,
      resolutionPost: {
        id: 9,
        number: 3,
        author: postBy({ handle: 'kenji' }).author,
        excerpt: 'Use a Hash.',
        markedBy: postBy({ handle: 'erikschierboom' }).author,
        ...resolutionPost,
      },
    } as ForumThread)

  it('shows who resolved it, who marked it and how the resolution starts', () => {
    render(<Post post={original} thread={solved({})} viewerState={null} />)

    expect(screen.getByText('kenji').closest('a')).toBeNull()
    expect(screen.getByText('Jump to post')).toBeInTheDocument()
    expect(
      screen.getByRole('link', { name: 'Go to the resolution' })
    ).toHaveAttribute('href', '/forum/t/welcome/71/3')
    expect(screen.getByText('Use a Hash.')).toBeInTheDocument()
  })

  it('says only that it is resolved while the resolution is being checked', () => {
    render(
      <Post
        post={original}
        thread={solved({ author: null, excerpt: '' })}
        viewerState={null}
      />
    )

    expect(screen.getByText('Resolved')).toBeInTheDocument()
    expect(screen.queryByText('kenji')).toBeNull()
  })
})

describe('A deleted opening post', () => {
  it('shows a placeholder in its place, keeping its number', () => {
    const { container } = render(
      <Post
        post={{ ...postBy({}), number: 1, author: null, isDeleted: true }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(container).toHaveTextContent(/^This post has been deleted$/)
    expect(container.querySelector('#post-1')).toBeInTheDocument()
  })

  it('offers its author Delete thread, and leaves moderators to their box', () => {
    const viewerState = { canDeleteThread: true } as ThreadViewerState
    const deleted = { ...postBy({}), number: 1, author: null, isDeleted: true }

    mockViewer = { handle: 'alice', isModerator: false }
    const { unmount } = render(
      <Post post={deleted} thread={thread} viewerState={viewerState} />
    )
    expect(
      screen.getByRole('button', { name: 'Delete thread' })
    ).toBeInTheDocument()
    unmount()

    mockViewer = { handle: 'mod', isModerator: true }
    render(<Post post={deleted} thread={thread} viewerState={viewerState} />)
    expect(screen.queryByRole('button', { name: 'Delete thread' })).toBeNull()
    mockViewer = null
  })
})

describe('A post being checked', () => {
  it('keeps its place, without its author or content', () => {
    const { container } = render(
      <Post
        post={{ ...postBy({}), isBeingChecked: true }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(container).toHaveTextContent(
      /^Post hidden\. This post has been hidden while it gets checked by moderators\.$/
    )
    expect(container.querySelector('#post-2')).not.toBeNull()
    expect(container.querySelector('img')).toBeNull()
  })
})

describe('A post that others do not see as normal', () => {
  afterEach(() => {
    mockViewer = null
    jest.clearAllMocks()
  })

  it('tells its author that the post is being checked', () => {
    mockViewer = { handle: 'alice', isModerator: false }
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'awaiting_check', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(
      screen.getByText('This post is being checked by our moderation systems')
    ).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Approve' })).toBeNull()
    // They can still edit or delete it.
    expect(screen.getByTestId('post-actions')).toBeInTheDocument()
  })

  it('lets a moderator approve a post waiting for Jev', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(approvePost as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'awaiting_check', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(
      screen.getByText('This post is being checked by our moderation systems')
    ).toBeInTheDocument()
    expect(
      screen.getByRole('button', { name: 'Disable user' })
    ).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'Approve' }))

    expect(approvePost).toHaveBeenCalledWith(1)
    expect(approveUser).not.toHaveBeenCalled()
    expect(decideOnReportedPost).not.toHaveBeenCalled()
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
  })

  it('lets a moderator delete a post waiting for Jev once they confirm', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    const result = { post: null, thread, isThreadDeleted: false }
    ;(deletePost as jest.Mock).mockResolvedValue(result)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'awaiting_check', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(deletePost).not.toHaveBeenCalled()
    await userEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(deletePost).toHaveBeenCalledWith(1)
    await waitFor(() =>
      expect(mockThreadPage.postDeleted).toHaveBeenCalledWith(1, result)
    )
    expect(toast.success).toHaveBeenCalledWith('Post deleted.')
  })

  it('tells the author that moderators are checking a flagged post', () => {
    mockViewer = { handle: 'alice', isModerator: false }
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'flagged', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(
      screen.getByText('This post has been flagged').closest('p')
    ).toHaveTextContent(
      'This post has been flagged. Our moderators will check it shortly. It is hidden until then.'
    )
    expect(screen.queryByRole('button', { name: 'Delete' })).toBeNull()
  })

  it('lets a moderator delete a flagged post', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(decideOnReportedPost as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'flagged', reviewItemId: 12 },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('This post needs checking')).toBeInTheDocument()
    expect(screen.queryByTestId('post-actions')).not.toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Approve' })).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(decideOnReportedPost).not.toHaveBeenCalled()
    expect(
      screen.getByText(
        "It will be removed from the thread. This can't be undone."
      )
    ).toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'reject')
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
    expect(toast.success).toHaveBeenCalledWith('Post deleted.')
  })

  it('goes to the category when a moderator deletes a flagged opening post nobody else replied to', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(decideOnReportedPost as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          number: 1,
          moderation: { state: 'flagged', reviewItemId: 12 },
        }}
        thread={{ ...thread, postsCount: 3 }}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(screen.getByText('Delete this post?')).toBeInTheDocument()
    expect(
      screen.getByText(/the thread will be deleted with it/)
    ).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'reject')
    await waitFor(() =>
      expect(mockThreadPage.threadDeleted).toHaveBeenCalledWith({
        ...thread,
        postsCount: 3,
      })
    )
    expect(mockReload).not.toHaveBeenCalled()
    expect(toast.success).toHaveBeenCalledWith('Thread deleted.')
  })

  it('keeps the thread when a moderator deletes a flagged opening post after someone else replied', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(decideOnReportedPost as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          number: 1,
          moderation: { state: 'flagged', reviewItemId: 12 },
        }}
        thread={{ ...thread, postsCount: 3 }}
        viewerState={
          {
            deletingOpeningPostDeletesThread: false,
          } as ThreadViewerState
        }
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(
      screen.getByText(/The thread and its replies will stay/)
    ).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'reject')
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
    expect(mockThreadPage.threadDeleted).not.toHaveBeenCalled()
    expect(toast.success).toHaveBeenCalledWith('Post deleted.')
  })

  it('lets a moderator approve a reported post, which stays usable', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(decideOnReportedPost as jest.Mock).mockResolvedValue(undefined)
    const { container } = render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'reported', reviewItemId: 12 },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('This post needs checking')).toBeInTheDocument()
    expect(
      container.querySelector('[data-post-moderated]')
    ).not.toBeInTheDocument()
    expect(
      screen.getByRole('button', { name: 'Disable user' })
    ).toBeInTheDocument()
    expect(screen.getByTestId('post-actions')).toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: 'Approve' }))

    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'approve')
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
  })

  it('lets a moderator disable the author of a flagged post once they confirm', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(disableUser as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'flagged', reviewItemId: 12 },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Disable user' }))
    expect(disableUser).not.toHaveBeenCalled()
    expect(screen.getByText('Disable alice?')).toBeInTheDocument()
    expect(
      screen.getByText(
        "They won't be able to sign in, and everything they wrote will be hidden."
      )
    ).toBeInTheDocument()

    await userEvent.click(
      screen.getAllByRole('button', { name: 'Disable user' })[1]
    )

    expect(disableUser).toHaveBeenCalledWith('alice', 1)
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
  })

  it('goes to the category when a moderator disables the author of an opening post nobody else replied to', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(disableUser as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          number: 1,
          moderation: { state: 'flagged', reviewItemId: 12 },
        }}
        thread={{ ...thread, postsCount: 3 }}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Disable user' }))
    await userEvent.click(
      screen.getAllByRole('button', { name: 'Disable user' })[1]
    )

    expect(disableUser).toHaveBeenCalledWith('alice', 1)
    await waitFor(() =>
      expect(mockThreadPage.threadDeleted).toHaveBeenCalledWith({
        ...thread,
        postsCount: 3,
      })
    )
    expect(mockReload).not.toHaveBeenCalled()
  })

  it('tells the author that moderators are checking their post while they are in purgatory', () => {
    mockViewer = { handle: 'alice', isModerator: false }
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'author_in_purgatory', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(
      screen.getByText('This post has been flagged').closest('p')
    ).toHaveTextContent(
      'This post has been flagged. Our moderators will check it shortly. It is hidden until then.'
    )
    expect(screen.queryByRole('button', { name: 'Approve' })).toBeNull()
  })

  it('lets a moderator approve the author of a post in purgatory once they confirm', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(approveUser as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'author_in_purgatory', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('This post needs checking')).toBeInTheDocument()
    expect(
      screen.getByRole('button', { name: 'Disable user' })
    ).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'Approve' }))
    expect(approveUser).not.toHaveBeenCalled()
    expect(screen.getByText('Approve alice?')).toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: 'Approve user' }))

    expect(approveUser).toHaveBeenCalledWith('alice')
    expect(decideOnReportedPost).not.toHaveBeenCalled()
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
  })

  it('lets a moderator delete a post in purgatory once they confirm', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    const result = { post: null, thread, isThreadDeleted: false }
    ;(deletePost as jest.Mock).mockResolvedValue(result)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'author_in_purgatory', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(deletePost).not.toHaveBeenCalled()
    await userEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(deletePost).toHaveBeenCalledWith(1)
    await waitFor(() =>
      expect(mockThreadPage.postDeleted).toHaveBeenCalledWith(1, result)
    )
    expect(toast.success).toHaveBeenCalledWith('Post deleted.')
  })

  it('deletes the thread when a moderator deletes an opening post in purgatory', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    const result = { post: null, thread, isThreadDeleted: true }
    ;(deletePost as jest.Mock).mockResolvedValue(result)
    render(
      <Post
        post={{
          ...postBy({}),
          threadId: 71,
          number: 1,
          moderation: { state: 'author_in_purgatory', reviewItemId: null },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Delete' }))
    expect(
      screen.getByText(/the thread will be deleted with it/)
    ).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'Delete post' }))

    expect(deletePost).toHaveBeenCalledWith(1)
    await waitFor(() =>
      expect(mockThreadPage.postDeleted).toHaveBeenCalledWith(1, result)
    )
    expect(toast.success).toHaveBeenCalledWith('Thread deleted.')
  })

  it('uses the review item of a post in purgatory when it has one', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(decideOnReportedPost as jest.Mock).mockResolvedValue(undefined)
    render(
      <Post
        post={{
          ...postBy({}),
          moderation: { state: 'author_in_purgatory', reviewItemId: 12 },
        }}
        thread={thread}
        viewerState={null}
      />
    )

    await userEvent.click(screen.getByRole('button', { name: 'Approve' }))

    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'approve')
    expect(approveUser).not.toHaveBeenCalled()
  })
})

describe('Choosing posts to move', () => {
  beforeEach(() => {
    mockViewer = { handle: 'mod', isModerator: true }
    act(() => usePostSelection.getState().start(71))
  })
  afterEach(() => act(() => usePostSelection.getState().stop()))

  it('offers a reply', () => {
    render(<Post post={postBy({})} thread={thread} viewerState={null} />)

    expect(
      screen.getByRole('checkbox', { name: 'Move this post' })
    ).toBeInTheDocument()
  })

  it('offers no deleted post, and no post being checked', () => {
    render(
      <>
        <Post
          post={{ ...postBy({}), author: null, isDeleted: true }}
          thread={thread}
          viewerState={null}
        />
        <Post
          post={{
            ...postBy({}),
            moderation: { state: 'flagged', reviewItemId: 3 },
          }}
          thread={thread}
          viewerState={null}
        />
      </>
    )

    expect(screen.queryByRole('checkbox')).toBeNull()
  })
})
