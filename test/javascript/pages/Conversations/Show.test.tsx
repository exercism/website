import React from 'react'
import { act, render, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import Show from '@/pages/Conversations/Show'
import type { ConversationMessage } from '@/components/conversations/types'
import type { PageMeta } from '@/inertia/PageHead'
import { fetchJSON } from '@/utils/fetch-json'
import { router } from '@inertiajs/react'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'
import type { ConversationChange } from '@/channels/conversationsChannel'
import { copy, person } from '../../components/conversations/copy'

jest.mock('@inertiajs/react', () => ({
  Link: ({ href, children }) => <a href={href}>{children}</a>,
  router: { reload: jest.fn() },
}))
jest.mock('@/inertia/PageHead', () => ({ PageHead: () => null }))
jest.mock('@/hooks/conversations/use-conversation-updates', () => ({
  useConversationUpdates: jest.fn(),
}))
jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
const mockFetch = fetchJSON as jest.Mock
const mockUpdates = useConversationUpdates as jest.Mock

beforeEach(() => {
  mockFetch.mockReset()
  mockUpdates.mockReset()
})

// A change to the open conversation, as the channel sends it.
const changed = (change: Record<string, unknown>) =>
  act(() =>
    mockUpdates.mock.calls[mockUpdates.mock.calls.length - 1][0].onOpenChanged({
      conversationId: 1,
      ...change,
    })
  )

const message = (id: number, handle: string, text: string) =>
  ({
    id,
    author: person(handle),
    contentMarkdown: handle === 'me' ? text : null,
    contentHtml: `<p>${text}</p>`,
    createdAt: '2026-12-09T10:00:00Z',
    editedAt: null,
    isOwn: handle === 'me',
    links: handle === 'me' ? { self: `/api/m/${id}` } : null,
  } as ConversationMessage)

const conversation = {
  id: 1,
  people: [person('bob')],
  isMuted: false,
  messageCount: 3,
  starter: { author: person('bob'), createdAt: '2026-12-09T10:00:00Z' },
  links: {
    index: '/messages',
    messages: '/api/v2/m',
    mute: '/api/v2/mute',
    reading: '/api/v2/reading',
  },
}

const page = (
  messages: ConversationMessage[],
  lastReadMessageId = 0,
  hasEarlierMessages = false
) => (
  <Show
    copy={copy}
    conversation={conversation}
    messages={messages}
    hasEarlierMessages={hasEarlierMessages}
    lastReadMessageId={lastReadMessageId}
    meta={{} as PageMeta}
    conversations={[]}
    hasMoreConversations={false}
    canStart={false}
    isAdmin={false}
    links={{
      conversations: '/api/v2/conversations',
      create: '/api/v2/c',
      existing: '/api/v2/e',
      recipients: '/api/v2/r',
    }}
  />
)

const renderPage = (
  messages: ConversationMessage[],
  lastReadMessageId = 0,
  hasEarlierMessages = false
) => render(page(messages, lastReadMessageId, hasEarlierMessages))

test('shows the people and the messages, with a marker before the new ones', () => {
  renderPage(
    [
      message(1, 'bob', 'Old'),
      message(2, 'me', 'Mine'),
      message(3, 'bob', 'New'),
    ],
    2
  )

  expect(screen.getByRole('heading', { level: 2 })).toHaveTextContent('bob')
  expect(screen.getByText('Old')).toBeInTheDocument()
  const items = screen.getAllByRole('listitem')
  expect(within(items[2]).getByText(copy.newMessages)).toBeInTheDocument()
  expect(within(items[0]).queryByText(copy.newMessages)).not.toBeInTheDocument()
  expect(within(items[1]).queryByText(copy.newMessages)).not.toBeInTheDocument()
})

test('says when there are no messages', () => {
  renderPage([])

  expect(screen.getByText(copy.noMessages)).toBeInTheDocument()
})

test('a reply appears at the bottom', async () => {
  mockFetch.mockResolvedValue({ message: message(4, 'me', 'A reply') })
  renderPage([message(1, 'bob', 'Hi')])

  await userEvent.type(screen.getByLabelText(copy.replyLabel), 'A reply')
  await userEvent.click(screen.getByRole('button', { name: copy.send }))

  expect(mockFetch).toHaveBeenCalledWith('/api/v2/m', {
    method: 'POST',
    body: JSON.stringify({ content_markdown: 'A reply' }),
  })
  await waitFor(() =>
    expect(screen.getByLabelText(copy.replyLabel)).toHaveValue('')
  )
  const items = screen.getAllByRole('listitem')
  expect(items[items.length - 1]).toHaveTextContent('A reply')
})

test('a reply that has already arrived with the other messages shows once', async () => {
  let respond: (value: unknown) => void = () => {}
  mockFetch.mockReturnValue(new Promise((resolve) => (respond = resolve)))
  const { rerender } = renderPage([message(1, 'bob', 'Hi')])

  await userEvent.type(screen.getByLabelText(copy.replyLabel), 'A reply')
  await userEvent.click(screen.getByRole('button', { name: copy.send }))
  rerender(page([message(1, 'bob', 'Hi'), message(4, 'me', 'A reply')]))
  respond({ message: message(4, 'me', 'A reply') })

  await waitFor(() =>
    expect(screen.getByLabelText(copy.replyLabel)).toHaveValue('')
  )
  expect(screen.getAllByText('A reply')).toHaveLength(1)
})

test('shows how many messages the conversation has, with those not loaded', () => {
  renderPage([message(3, 'bob', 'Latest')], 0, true)

  expect(screen.getByText('3')).toBeInTheDocument()
})

test('a message that arrives is added, and an edit or deletion changes it', () => {
  renderPage([message(1, 'bob', 'Hi')])

  changed({ change: 'message_created', message: message(2, 'bob', 'Again') })
  expect(screen.getByText('Again')).toBeInTheDocument()

  changed({ change: 'message_updated', message: message(2, 'bob', 'Edited') })
  expect(screen.getByText('Edited')).toBeInTheDocument()
  expect(screen.queryByText('Again')).not.toBeInTheDocument()

  changed({ change: 'message_deleted', messageId: 2 })
  expect(screen.queryByText('Edited')).not.toBeInTheDocument()
  expect(screen.getAllByRole('listitem')).toHaveLength(1)
})

test('any other change loads the conversation again', () => {
  renderPage([message(1, 'bob', 'Hi')])

  changed({})

  expect(router.reload).toHaveBeenCalledWith({
    only: ['conversation', 'messages', 'has_earlier_messages'],
  })
})

test('the new messages marker goes once the viewer replies', async () => {
  mockFetch.mockResolvedValue({ message: message(4, 'me', 'A reply') })
  renderPage([message(1, 'bob', 'Old'), message(2, 'bob', 'New')], 1)
  expect(screen.getByText(copy.newMessages)).toBeInTheDocument()

  await userEvent.type(screen.getByLabelText(copy.replyLabel), 'A reply')
  await userEvent.click(screen.getByRole('button', { name: copy.send }))

  await waitFor(() =>
    expect(screen.queryByText(copy.newMessages)).not.toBeInTheDocument()
  )
})

test('a message that arrives while the page is open is not marked new', () => {
  renderPage([message(1, 'bob', 'Hi')], 1)

  changed({ change: 'message_created', message: message(2, 'bob', 'Again') })

  expect(screen.queryByText(copy.newMessages)).not.toBeInTheDocument()
})
