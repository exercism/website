import React from 'react'
import { render, screen } from '@testing-library/react'
import { ThreadRow } from '@/components/forum/threads/ThreadRow'
import type { ForumThreadSummary, ForumUser } from '@/components/forum/types'

jest.mock('@inertiajs/react', () => ({
  Link: ({ children, href }: { children: React.ReactNode; href: string }) => (
    <a href={href}>{children}</a>
  ),
}))

const user = (handle: string) =>
  ({ handle, avatarUrl: `/avatars/${handle}` } as ForumUser)

const thread = (extra: Partial<ForumThreadSummary>) =>
  ({
    id: 71,
    slug: 'welcome',
    title: 'Welcome',
    category: { id: 'programming', slug: 'programming', name: 'Programming' },
    track: null,
    exercise: null,
    author: user('alice'),
    lastPoster: user('erik'),
    participants: [],
    postsCount: 6,
    likesCount: 0,
    viewsCount: 10,
    isResolved: false,
    isPinned: false,
    isClosed: false,
    createdAt: '2026-12-01T09:00:00Z',
    lastPostedAt: '2026-12-02T09:00:00Z',
    links: { self: '/forum/t/welcome/71' },
    ...extra,
  } as ForumThreadSummary)

describe('ThreadRow', () => {
  it('shows everyone in the People column, in order', () => {
    const handles = ['alice', 'bob', 'carol', 'dave', 'erik']
    render(
      <ThreadRow
        thread={thread({ participants: handles.map(user) })}
        state={undefined}
      />
    )

    expect(
      screen.getAllByTitle(/^(alice|bob|carol|dave|erik)$/).map((p) => p.title)
    ).toEqual(handles)
  })

  it('shows the starter when the thread has no participants stored', () => {
    render(<ThreadRow thread={thread({})} state={undefined} />)

    expect(screen.getByTitle('alice')).toBeInTheDocument()
  })
})
