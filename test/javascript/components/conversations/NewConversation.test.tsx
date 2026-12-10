import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { router } from '@inertiajs/react'
import { NewConversationForm } from '@/components/conversations/NewConversation'
import { fetchJSON } from '@/utils/fetch-json'
import type { ConversationSummary } from '@/components/conversations/types'
import { copy, person } from './copy'

jest.mock('@inertiajs/react', () => ({
  router: { visit: jest.fn() },
  Link: ({
    href,
    onClick,
    children,
  }: {
    href: string
    onClick: () => void
    children: React.ReactNode
  }) => (
    <a
      href={href}
      onClick={(event) => {
        event.preventDefault()
        onClick()
      }}
    >
      {children}
    </a>
  ),
}))
jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
// CodeMirror needs a real browser, so the forum's editor is a textarea here.
jest.mock('@/components/forum/composer/MarkdownEditor', () => ({
  MarkdownEditor: ({
    label,
    value,
    onChange,
    preview,
  }: {
    label: string
    value: string
    onChange: (value: string) => void
    preview: React.ReactNode
  }) => (
    <>
      <textarea
        aria-label={label}
        value={value}
        onChange={(event) => onChange(event.target.value)}
      />
      {preview}
    </>
  ),
}))
const mockPreview = jest.fn()
jest.mock('@/components/forum/composer/MarkdownPreview', () => ({
  MarkdownPreview: (props: unknown) => {
    mockPreview(props)
    return null
  },
}))

const mockFetch = fetchJSON as jest.Mock
const links = {
  conversations: '/api/v2/conversations',
  create: '/api/v2/conversations',
  recipients: '/api/v2/r',
  preview: '/api/v2/p',
}

beforeEach(() => {
  mockFetch.mockReset()
  ;(router.visit as jest.Mock).mockReset()
})

const conversation = (id: number, handles: string[]): ConversationSummary => ({
  id,
  people: handles.map(person),
  latestMessage: null,
  lastMessageAt: null,
  messageCount: 1,
  unreadCount: 0,
  isMuted: false,
  links: { self: `/messages/${id}` },
})

const open = async (
  isAdmin = false,
  conversations: ConversationSummary[] = [],
  onClose = jest.fn()
) => {
  render(
    <NewConversationForm
      copy={copy}
      links={links}
      isAdmin={isAdmin}
      conversations={conversations}
      onClose={onClose}
    />
  )
}

const choose = async (query: string, handle: string) => {
  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    query
  )
  await userEvent.click(
    await screen.findByRole('button', { name: new RegExp(handle) })
  )
}

const existingText = /You already have a conversation with/

test('the preview renders with the messages endpoint', async () => {
  await open()
  mockFetch.mockResolvedValue({ html: '<p>Hi</p>' })

  const { renderMarkdown } = mockPreview.mock.lastCall[0] as {
    renderMarkdown: (markdown: string) => Promise<string>
  }

  await expect(renderMarkdown('Hi')).resolves.toBe('<p>Hi</p>')
  expect(mockFetch).toHaveBeenCalledWith('/api/v2/p', {
    method: 'POST',
    body: JSON.stringify({ content_markdown: 'Hi' }),
  })
})

test('the form says who can be messaged', async () => {
  await open()

  expect(
    screen.getByText(copy.newConversation.whoSuperTrusted)
  ).toBeInTheDocument()
  expect(
    screen.getByRole('button', { name: copy.newConversation.start })
  ).toBeDisabled()
})

test('admins are told they can message anyone', async () => {
  await open(true)

  expect(screen.getByText(copy.newConversation.whoAdmin)).toBeInTheDocument()
})

test('searches by handle, then starts the conversation and opens it', async () => {
  mockFetch.mockImplementation((url: string) => {
    if (url.startsWith(links.recipients))
      return Promise.resolve({ users: [person('alice')] })

    return Promise.resolve({ conversation: { links: { self: '/messages/9' } } })
  })
  await open()

  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    'ali'
  )
  await userEvent.click(await screen.findByRole('button', { name: /alice/ }))
  await userEvent.type(
    screen.getByLabelText(copy.newConversation.messageLabel),
    'Hello'
  )
  await userEvent.click(
    screen.getByRole('button', { name: copy.newConversation.start })
  )

  expect(mockFetch).toHaveBeenCalledWith('/api/v2/r?q=ali', {
    method: 'GET',
    body: undefined,
  })
  expect(mockFetch).toHaveBeenCalledWith(links.create, {
    method: 'POST',
    body: JSON.stringify({ handles: ['alice'], content_markdown: 'Hello' }),
  })
  await waitFor(() => expect(router.visit).toHaveBeenCalledWith('/messages/9'))
})

test('a chosen person can be removed', async () => {
  mockFetch.mockResolvedValue({ users: [person('alice')] })
  await open()

  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    'ali'
  )
  await userEvent.click(await screen.findByRole('button', { name: /alice/ }))
  await userEvent.click(screen.getByRole('button', { name: 'Remove alice' }))

  expect(
    screen.queryByRole('button', { name: 'Remove alice' })
  ).not.toBeInTheDocument()
})

test('says when nobody matches', async () => {
  mockFetch.mockResolvedValue({ users: [] })
  await open()

  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    'zzz'
  )

  expect(
    await screen.findByText(copy.newConversation.noMatches)
  ).toBeInTheDocument()
})

test("shows the API's error", async () => {
  mockFetch.mockImplementation((url: string) => {
    if (url.startsWith(links.recipients))
      return Promise.resolve({ users: [person('alice')] })

    return Promise.reject(
      new Response(
        JSON.stringify({ error: { type: 'x', message: 'Not allowed' } }),
        { status: 403 }
      )
    )
  })
  await open()

  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    'ali'
  )
  await userEvent.click(await screen.findByRole('button', { name: /alice/ }))
  await userEvent.type(
    screen.getByLabelText(copy.newConversation.messageLabel),
    'Hello'
  )
  await userEvent.click(
    screen.getByRole('button', { name: copy.newConversation.start })
  )

  expect(await screen.findByText('Not allowed')).toBeInTheDocument()
  expect(router.visit).not.toHaveBeenCalled()
})

test('the suggestions close on Escape', async () => {
  mockFetch.mockResolvedValue({ users: [person('alice')] })
  await open()

  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    'ali'
  )
  expect(
    await screen.findByRole('button', { name: /alice/ })
  ).toBeInTheDocument()
  await userEvent.type(
    screen.getByLabelText(copy.newConversation.searchLabel),
    '{esc}'
  )

  expect(
    screen.queryByRole('button', { name: /alice/ })
  ).not.toBeInTheDocument()
})

test('says when the viewer already has a conversation with exactly these people', async () => {
  mockFetch.mockImplementation((url: string) =>
    Promise.resolve({
      users: url.includes('q=ali') ? [person('alice')] : [person('bob')],
    })
  )
  const onClose = jest.fn()
  await open(
    false,
    [conversation(1, ['alice']), conversation(2, ['alice', 'bob'])],
    onClose
  )

  await choose('bo', 'bob')
  await choose('ali', 'alice')

  const notice = await screen.findByText(existingText)
  expect(notice).toHaveTextContent(
    'You already have a conversation with alice and bob. Your message will be added to that conversation. Click here to go to that conversation instead.'
  )
  const link = screen.getByRole('link', { name: 'Click here' })
  expect(link).toHaveAttribute('href', '/messages/2')
  await userEvent.click(link)
  expect(onClose).toHaveBeenCalled()
})

test('says nothing for a conversation with more people than were chosen', async () => {
  mockFetch.mockResolvedValue({ users: [person('bob')] })
  await open(false, [conversation(2, ['alice', 'bob'])])

  await choose('bo', 'bob')
  await new Promise((resolve) => setTimeout(resolve, 700))

  expect(screen.queryByText(existingText)).not.toBeInTheDocument()
})
