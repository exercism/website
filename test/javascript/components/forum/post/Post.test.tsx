/* eslint-disable testing-library/no-container, testing-library/no-node-access, testing-library/prefer-presence-queries -- These tests check markup that has no accessible role, such as which links point to a profile and the anchor id of a post. */
import React from 'react'
import { act, render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { Post } from '@/components/forum/post/Post'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
  ForumViewer,
  ResolutionPostSummary,
} from '@/components/forum/types'
import {
  approveUser,
  decideOnReportedPost,
  deletePost,
  deleteThread,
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
  approveUser: jest.fn(),
  decideOnReportedPost: jest.fn(),
  deletePost: jest.fn(),
  deleteThread: jest.fn(),
  disableUser: jest.fn(),
}))
jest.mock('@/components/forum/post/PostActions', () => ({
  PostActions: () => null,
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

  it('shows no reputation for a deleted user', () => {
    render(
      <Post
        post={{ ...postBy({}), author: null }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('deleted-user')).toBeInTheDocument()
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

describe('Original post of a solved thread', () => {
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

  it('shows who solved it, who marked it and how the answer starts', () => {
    render(<Post post={original} thread={solved({})} viewerState={null} />)

    expect(screen.getByText('kenji').closest('a')).toBeNull()
    expect(
      screen.getByText('Marked as solved by erikschierboom')
    ).toBeInTheDocument()
    expect(
      screen.getByRole('link', { name: 'Go to the answer' })
    ).toHaveAttribute('href', '/forum/t/welcome/71/3')
    expect(screen.getByText('Use a Hash.')).toBeInTheDocument()
  })

  it('says only that it is solved while the answer is being checked', () => {
    render(
      <Post
        post={original}
        thread={solved({ author: null, excerpt: '' })}
        viewerState={null}
      />
    )

    expect(screen.getByText('Solved')).toBeInTheDocument()
    expect(screen.queryByText('kenji')).toBeNull()
  })
})

describe('Deleted post', () => {
  it('shows a placeholder in its place, keeping its number', () => {
    const { container } = render(
      <Post
        post={{ ...postBy({}), author: null, isDeleted: true }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('Post deleted').closest('p')).toHaveTextContent(
      'Post deleted. This post was deleted by its author.'
    )
    expect(container.querySelector('#post-2')).toBeInTheDocument()
  })

  it('shows moderators what it said, marked as deleted', () => {
    render(
      <Post
        post={{ ...postBy({}), isDeleted: true }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(
      screen.getByText(
        'This post was deleted by its author. Only moderators can see it.'
      )
    ).toBeInTheDocument()
    expect(screen.getByText('alice')).toBeInTheDocument()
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

  it('tells its author that only they and the moderators can see it', () => {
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
      screen.getByText(
        'Only you and the moderators can see this post until it has been checked.'
      )
    ).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Approve' })).toBeNull()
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
    expect(screen.getByRole('button', { name: 'Approve' })).toBeInTheDocument()
    const confirm = jest.spyOn(window, 'confirm').mockReturnValueOnce(false)
    const button = screen.getByRole('button', { name: 'Delete' })
    await userEvent.click(button)
    expect(decideOnReportedPost).not.toHaveBeenCalled()

    confirm.mockReturnValueOnce(true)
    await userEvent.click(button)

    expect(confirm).toHaveBeenLastCalledWith('Delete this post?')
    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'reject')
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
    confirm.mockRestore()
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

    await userEvent.click(screen.getByRole('button', { name: 'Approve' }))

    expect(decideOnReportedPost).toHaveBeenCalledWith(12, 'approve')
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
  })

  it('lets a moderator disable the author of a flagged post once they confirm', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(disableUser as jest.Mock).mockResolvedValue(undefined)
    const confirm = jest.spyOn(window, 'confirm').mockReturnValueOnce(false)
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

    const button = screen.getByRole('button', { name: 'Disable user' })
    await userEvent.click(button)
    expect(disableUser).not.toHaveBeenCalled()

    confirm.mockReturnValueOnce(true)
    await userEvent.click(button)

    expect(confirm).toHaveBeenLastCalledWith(
      "Disable alice? They won't be able to sign in, and everything they wrote will be hidden."
    )
    expect(disableUser).toHaveBeenCalledWith('alice')
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
    confirm.mockRestore()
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
    const confirm = jest.spyOn(window, 'confirm').mockReturnValueOnce(false)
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
    const button = screen.getByRole('button', { name: 'Approve' })
    await userEvent.click(button)
    expect(approveUser).not.toHaveBeenCalled()

    confirm.mockReturnValueOnce(true)
    await userEvent.click(button)

    expect(confirm).toHaveBeenLastCalledWith(
      "Approve alice? They won't be checked again, and everyone will see what they wrote."
    )
    expect(approveUser).toHaveBeenCalledWith('alice')
    expect(decideOnReportedPost).not.toHaveBeenCalled()
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
    confirm.mockRestore()
  })

  it('lets a moderator delete a post in purgatory once they confirm', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(deletePost as jest.Mock).mockResolvedValue({})
    const confirm = jest.spyOn(window, 'confirm').mockReturnValueOnce(false)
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

    const button = screen.getByRole('button', { name: 'Delete' })
    await userEvent.click(button)
    expect(deletePost).not.toHaveBeenCalled()

    confirm.mockReturnValueOnce(true)
    await userEvent.click(button)

    expect(confirm).toHaveBeenLastCalledWith('Delete this post?')
    expect(deletePost).toHaveBeenCalledWith(1)
    await waitFor(() => expect(mockReload).toHaveBeenCalled())
    confirm.mockRestore()
  })

  it('deletes the thread when a moderator deletes an opening post in purgatory', async () => {
    mockViewer = { handle: 'mod', isModerator: true }
    ;(deleteThread as jest.Mock).mockResolvedValue({})
    const confirm = jest.spyOn(window, 'confirm').mockReturnValue(true)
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

    expect(deleteThread).toHaveBeenCalledWith(71)
    expect(deletePost).not.toHaveBeenCalled()
    confirm.mockRestore()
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
          post={{ ...postBy({}), isDeleted: true }}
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
