import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { ConversationList } from '@/components/conversations/ConversationList'
import type { ConversationSummary } from '@/components/conversations/types'
import { copy, person } from './copy'

jest.mock('@inertiajs/react', () => ({
  Link: ({ href, className, children }) => (
    <a href={href} className={className}>
      {children}
    </a>
  ),
}))

const conversation = (
  overrides: Partial<ConversationSummary>
): ConversationSummary => ({
  id: 1,
  people: [person('bob')],
  latestMessage: { authorHandle: 'bob', excerpt: 'Hello there' },
  lastMessageAt: '2026-12-09T10:00:00Z',
  messageCount: 4,
  unreadCount: 0,
  isMuted: false,
  links: { self: '/messages/1' },
  ...overrides,
})

test('says when there are no conversations', () => {
  const { unmount } = render(
    <ConversationList conversations={[]} copy={copy} />
  )

  expect(screen.getByRole('status')).toHaveTextContent(copy.empty)
  expect(screen.getByText(copy.emptyText)).toBeInTheDocument()
  unmount()

  render(<ConversationList conversations={[]} copy={copy} canStart />)
  expect(screen.getByText(copy.emptyTextCanStart)).toBeInTheDocument()
})

test('links to each conversation with its people and latest message', () => {
  render(
    <ConversationList
      conversations={[
        conversation({}),
        conversation({
          id: 2,
          people: [person('carol'), person('dave')],
          links: { self: '/messages/2' },
        }),
      ]}
      copy={copy}
    />
  )

  const links = screen.getAllByRole('link')
  expect(links.map((link) => link.getAttribute('href'))).toEqual([
    '/messages/1',
    '/messages/2',
  ])
  expect(links[0]).toHaveTextContent('bob')
  expect(links[0]).toHaveTextContent('bob: Hello there')
  expect(links[1]).toHaveTextContent('carol, dave')
})

test('marks unread and muted conversations', () => {
  render(
    <ConversationList
      conversations={[conversation({ unreadCount: 3, isMuted: true })]}
      copy={copy}
    />
  )

  expect(screen.getByTitle(copy.unread)).toHaveTextContent('3')
  expect(screen.getByText(copy.muted)).toBeInTheDocument()
})
