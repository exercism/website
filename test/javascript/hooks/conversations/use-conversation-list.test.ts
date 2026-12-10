import { act, renderHook, waitFor } from '@testing-library/react'
import { useConversationList } from '@/hooks/conversations/use-conversation-list'
import type { ConversationSummary } from '@/components/conversations/types'
import { fetchJSON } from '@/utils/fetch-json'

jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
const mockFetch = fetchJSON as jest.Mock

const conversation = (id: number, hour: number): ConversationSummary => ({
  id,
  people: [],
  latestMessage: null,
  lastMessageAt: `2026-12-09T${String(hour).padStart(2, '0')}:00:00Z`,
  messageCount: 1,
  unreadCount: 0,
  isMuted: false,
  links: { self: `/messages/${id}` },
})

beforeEach(() => mockFetch.mockReset())

const ids = (list: { conversations: ConversationSummary[] }) =>
  list.conversations.map(({ id }) => id)

test('loads the next page after the last conversation', async () => {
  mockFetch.mockResolvedValue({
    conversations: [conversation(1, 8)],
    meta: { hasMore: false },
  })
  const initial = [conversation(3, 10), conversation(2, 9)]
  const { result } = renderHook(() =>
    useConversationList(initial, true, '/api/c')
  )

  act(() => result.current.loadMore())

  await waitFor(() => expect(ids(result.current)).toEqual([3, 2, 1]))
  expect(mockFetch).toHaveBeenCalledWith('/api/c?after=2', { method: 'GET' })
  expect(result.current.hasMore).toBe(false)
})

test('moves a conversation that changed to its place', async () => {
  mockFetch.mockResolvedValue({ conversation: conversation(2, 11) })
  const initial = [conversation(3, 10), conversation(2, 9)]
  const { result } = renderHook(() =>
    useConversationList(initial, false, '/api/c')
  )

  act(() => result.current.refresh(2))

  await waitFor(() => expect(ids(result.current)).toEqual([2, 3]))
  expect(mockFetch).toHaveBeenCalledWith('/api/c/2', { method: 'GET' })
})

test('drops a conversation the viewer is no longer in', async () => {
  mockFetch.mockRejectedValue(new Response('{}', { status: 404 }))
  const initial = [conversation(3, 10), conversation(2, 9)]
  const { result } = renderHook(() =>
    useConversationList(initial, false, '/api/c')
  )

  act(() => result.current.refresh(3))

  await waitFor(() => expect(ids(result.current)).toEqual([2]))
})

test('sets the unread count of one conversation', () => {
  const initial = [conversation(3, 10), conversation(2, 9)]
  const { result } = renderHook(() =>
    useConversationList(initial, false, '/api/c')
  )

  act(() => result.current.setUnreadCount(2, 4))

  expect(result.current.conversations[1].unreadCount).toBe(4)
})
