/* eslint-disable testing-library/no-container, testing-library/no-node-access, testing-library/prefer-presence-queries -- These tests check markup that has no accessible role, such as which links point to a profile and the anchor id of a post. */
import React from 'react'
import { render, screen } from '@testing-library/react'
import { Post } from '@/components/forum/post/Post'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
} from '@/components/forum/types'

jest.mock('@inertiajs/react', () => ({
  Link: ({ only, ...props }: { only?: string[] }) => <a {...props} />,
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
    contentHTML: '',
    createdAt: '2026-11-01T00:00:00Z',
    isResolution: false,
  }
  return post as ForumPost
}

describe('Post author', () => {
  it("shows the author's flair and reputation beside their name", () => {
    render(
      <Post
        post={postBy({ handle: 'iHiD', flair: 'staff', reputation: '1,663' })}
        thread={thread}
        viewerState={null}
      />
    )

    expect(screen.getByAltText(/Staff's flair/)).toBeInTheDocument()
    expect(screen.getByLabelText('1,663 reputation')).toHaveTextContent('1,663')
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
