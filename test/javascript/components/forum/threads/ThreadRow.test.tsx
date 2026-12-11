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
    titleHtml: 'Welcome',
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
    isLocked: false,
    createdAt: '2026-12-01T09:00:00Z',
    lastPostedAt: '2026-12-02T09:00:00Z',
    links: { self: '/forum/t/welcome/71' },
    ...extra,
  } as ForumThreadSummary)

describe('ThreadRow', () => {
  it('shows the rendered title, with its emoji and track icons', () => {
    render(
      <ThreadRow
        thread={thread({
          title: 'Hi :wave: :lang-ruby:',
          titleHtml:
            'Hi 👋 <img src="/ruby.svg" alt="Ruby" title="Ruby" class="lang-icon"> &lt;b&gt;',
        })}
        state={undefined}
      />
    )

    expect(screen.getByText(/Hi 👋/)).toHaveTextContent('Hi 👋 <b>')
    expect(screen.getByRole('img', { name: 'Ruby' })).toHaveAttribute(
      'src',
      '/ruby.svg'
    )
  })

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

  it('names no starter while others can’t see the opening post', () => {
    const { container } = render(
      <ThreadRow
        thread={thread({ author: null, participants: [user('erik')] })}
        state={undefined}
      />
    )

    expect(container.textContent).not.toContain('Started by')
    expect(screen.getAllByTitle(/^\w+$/).map((p) => p.title)).toEqual(['erik'])
  })

  it('says what its numbers are', () => {
    const { container } = render(
      <ThreadRow
        thread={thread({ postsCount: 2, viewsCount: 1234, isPinned: true })}
        state={undefined}
      />
    )

    expect(container.textContent).toContain('1 reply')
    expect(container.textContent).toContain('1.2K views')
    // Once with the tags, and once with the counts on a phone. CSS shows one.
    expect(screen.getAllByText('Started by alice')).toHaveLength(2)
    expect(screen.getByRole('img', { name: 'Pinned' })).toBeInTheDocument()
  })

  it('uses the plural for other counts', () => {
    const { container } = render(
      <ThreadRow
        thread={thread({ postsCount: 4, viewsCount: 1 })}
        state={undefined}
      />
    )

    expect(container.textContent).toContain('3 replies')
    expect(container.textContent).toContain('1 view')
  })
})
