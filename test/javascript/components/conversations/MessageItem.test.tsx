import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { MessageItem } from '@/components/conversations/MessageItem'
import type { ConversationMessage } from '@/components/conversations/types'
import { fetchJSON } from '@/utils/fetch-json'
import { copy, person } from './copy'

jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
const mockFetch = fetchJSON as jest.Mock

const message = (
  overrides: Partial<ConversationMessage> = {}
): ConversationMessage => ({
  id: 5,
  author: person('alice'),
  contentMarkdown: 'Hello *there*',
  contentHtml: '<p>Hello <em>there</em></p>',
  createdAt: '2026-12-09T10:00:00Z',
  editedAt: null,
  isOwn: true,
  links: { self: '/api/v2/conversations/1/messages/5' },
  ...overrides,
})

const renderMessage = (
  props: Partial<ConversationMessage> = {},
  onUpdated = jest.fn(),
  onDeleted = jest.fn()
) =>
  render(
    <MessageItem
      message={message(props)}
      copy={copy}
      onUpdated={onUpdated}
      onDeleted={onDeleted}
    />
  )

beforeEach(() => mockFetch.mockReset())

test("shows the message's HTML and author", () => {
  renderMessage()

  expect(screen.getByText('there').tagName).toBe('EM')
  expect(screen.getByText('alice')).toBeInTheDocument()
})

test('marks an edited message', () => {
  renderMessage({ editedAt: '2026-12-09T11:00:00Z' })

  expect(screen.getByText(`(${copy.edited})`)).toBeInTheDocument()
})

test("other people's messages have no edit or delete buttons", () => {
  renderMessage({ isOwn: false, links: null, contentMarkdown: null })

  expect(
    screen.queryByRole('button', { name: copy.edit })
  ).not.toBeInTheDocument()
  expect(
    screen.queryByRole('button', { name: copy.delete })
  ).not.toBeInTheDocument()
})

test('editing sends the new markdown', async () => {
  const updated = message({ contentMarkdown: 'Changed', editedAt: 'now' })
  mockFetch.mockResolvedValue({ message: updated })
  const onUpdated = jest.fn()
  renderMessage({}, onUpdated)

  await userEvent.click(screen.getByRole('button', { name: copy.edit }))
  const editor = screen.getByLabelText(copy.edit)
  expect(editor).toHaveValue('Hello *there*')
  await userEvent.clear(editor)
  await userEvent.type(editor, 'Changed')
  await userEvent.click(screen.getByRole('button', { name: copy.save }))

  expect(mockFetch).toHaveBeenCalledWith('/api/v2/conversations/1/messages/5', {
    method: 'PATCH',
    body: JSON.stringify({ content_markdown: 'Changed' }),
  })
  await waitFor(() => expect(onUpdated).toHaveBeenCalledWith(updated))
})

test('deleting asks first in a dialog', async () => {
  mockFetch.mockResolvedValue({})
  const onDeleted = jest.fn()
  renderMessage({}, jest.fn(), onDeleted)

  await userEvent.click(screen.getByRole('button', { name: copy.delete }))
  expect(mockFetch).not.toHaveBeenCalled()
  expect(screen.getByText(copy.deleteMessage.description)).toBeInTheDocument()
  await userEvent.click(
    screen.getByRole('button', { name: copy.deleteMessage.button })
  )

  expect(mockFetch).toHaveBeenCalledWith('/api/v2/conversations/1/messages/5', {
    method: 'DELETE',
    body: undefined,
  })
  await waitFor(() => expect(onDeleted).toHaveBeenCalledWith(5))
})

test('cancelling the dialog deletes nothing', async () => {
  renderMessage()

  await userEvent.click(screen.getByRole('button', { name: copy.delete }))
  await userEvent.click(screen.getByRole('button', { name: copy.cancel }))

  expect(mockFetch).not.toHaveBeenCalled()
})
