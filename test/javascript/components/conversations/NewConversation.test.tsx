import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { router } from '@inertiajs/react'
import { NewConversationForm } from '@/components/conversations/NewConversation'
import { fetchJSON } from '@/utils/fetch-json'
import { copy, person } from './copy'

jest.mock('@inertiajs/react', () => ({ router: { visit: jest.fn() } }))
jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
// CodeMirror needs a real browser, so the forum's editor is a textarea here.
jest.mock('@/components/forum/composer/MarkdownEditor', () => ({
  MarkdownEditor: ({
    label,
    value,
    onChange,
  }: {
    label: string
    value: string
    onChange: (value: string) => void
  }) => (
    <textarea
      aria-label={label}
      value={value}
      onChange={(event) => onChange(event.target.value)}
    />
  ),
}))
jest.mock('@/components/forum/composer/MarkdownPreview', () => ({
  MarkdownPreview: () => null,
}))

const mockFetch = fetchJSON as jest.Mock
const links = { create: '/api/v2/conversations', recipients: '/api/v2/r' }

beforeEach(() => {
  mockFetch.mockReset()
  ;(router.visit as jest.Mock).mockReset()
})

const open = async (isAdmin = false) => {
  render(
    <NewConversationForm
      copy={copy}
      links={links}
      isAdmin={isAdmin}
      onCancel={jest.fn()}
    />
  )
}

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
