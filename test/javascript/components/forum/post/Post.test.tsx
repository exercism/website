/* eslint-disable testing-library/no-container, testing-library/no-node-access, testing-library/prefer-presence-queries -- These tests check markup that has no accessible role, such as which links point to a profile and the anchor id of a post. */
import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { Post } from '@/components/forum/post/Post'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
  ForumViewer,
} from '@/components/forum/types'
import { decideOnReportedPost, disableUser } from '@/utils/forum/api'

let mockViewer: Partial<ForumViewer> | null = null
const mockReload = jest.fn()

jest.mock('@inertiajs/react', () => ({
  Link: ({ only, ...props }: { only?: string[] }) => <a {...props} />,
  usePage: () => ({ props: { viewer: mockViewer } }),
  router: { reload: (...args: unknown[]) => mockReload(...args) },
}))
jest.mock('@/utils/forum/api', () => ({
  ...jest.requireActual('@/utils/forum/api'),
  decideOnReportedPost: jest.fn(),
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
      flair: null,
      reputation: '16',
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
  it('shows a Staff tag and the reputation beside their name', () => {
    render(
      <Post
        post={postBy({ handle: 'iHiD', flair: 'staff', reputation: '1,663' })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByText('Staff')).toBeInTheDocument()
    expect(screen.queryByAltText(/flair/)).toBeNull()
    expect(screen.getByLabelText('1,663 reputation')).toHaveTextContent('1,663')
  })

  it("keeps an insider's flair icon", () => {
    render(
      <Post
        post={postBy({ flair: 'insider' })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByAltText(/flair/)).toBeInTheDocument()
    expect(screen.queryByText('Staff')).toBeNull()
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
    expect(screen.queryByLabelText(/reputation/)).toBeNull()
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
  const solved = {
    ...thread,
    resolutionPost: { id: 9, number: 3 },
  } as ForumThread
  const original = { ...postBy({}), number: 1 }

  it('shows who solved it and how the answer starts', () => {
    const answer = {
      ...postBy({ handle: 'kenji' }),
      number: 3,
      contentHtml: '<p>Use a <code>Hash</code>.</p>',
    }
    render(
      <Post
        post={original}
        thread={solved}
        viewerState={null}
        answer={answer}
      />
    )

    expect(screen.getByText('kenji').closest('a')).toBeNull()
    expect(
      screen.getByRole('link', { name: 'Go to the answer' })
    ).toHaveAttribute('href', '/forum/t/welcome/71/3')
    expect(screen.getByText('Use a Hash.')).toBeInTheDocument()
  })

  it('only links to an answer on another page', () => {
    render(<Post post={original} thread={solved} viewerState={null} />)

    expect(
      screen.getByRole('link', { name: 'Go to the answer' })
    ).toHaveAttribute('href', '/forum/t/welcome/71/3')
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

    expect(
      screen.getByText('This post was deleted by its author')
    ).toBeInTheDocument()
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

describe('A post pending moderation', () => {
  it('keeps its place, without its author or content', () => {
    const { container } = render(
      <Post
        post={{ ...postBy({}), isBeingChecked: true }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(container).toHaveTextContent(/^This post is pending moderation$/)
    expect(container.querySelector('#post-2')).not.toBeNull()
    expect(container.querySelector('img')).toBeNull()
  })

  it('says a flagged post is being checked', () => {
    const { container } = render(
      <Post
        post={{ ...postBy({}), isBeingChecked: true, isFlagged: true }}
        thread={thread}
        viewerState={null}
      />
    )

    expect(container).toHaveTextContent(/^This is a post being checked$/)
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
      screen.getByText('This post is being checked by moderators')
    ).toBeInTheDocument()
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

  it('tells a moderator when its author is in purgatory', () => {
    mockViewer = { handle: 'mod', isModerator: true }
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
      screen.getByText(
        'Its author is in purgatory, so others see this post as pending moderation.'
      )
    ).toBeInTheDocument()
  })
})
