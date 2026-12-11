import { act, renderHook } from '@testing-library/react'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'
import type { ConversationChange } from '@/channels/conversationsChannel'

const mockDisconnect = jest.fn()
let mockOnChange: (change: ConversationChange) => void = () => {}
let mockOnReconnect: () => void = () => {}
jest.mock('@/channels/conversationsChannel', () => ({
  ConversationsChannel: jest
    .fn()
    .mockImplementation((onChange, onReconnect) => {
      mockOnChange = onChange
      mockOnReconnect = onReconnect
      return { disconnect: mockDisconnect }
    }),
}))

const onOpenChanged = jest.fn()
const onListChanged = jest.fn()
const onReconnect = jest.fn()

// Waits for the channel's module to load.
const subscribe = async (openId?: number) => {
  const view = renderHook(
    ({ id }: { id?: number }) =>
      useConversationUpdates({
        openId: id,
        onOpenChanged,
        onListChanged,
        onReconnect,
      }),
    { initialProps: { id: openId } }
  )
  await act(() => Promise.resolve())
  return view
}

const change = (conversationId: number) =>
  act(() => {
    mockOnChange({ conversationId })
  })

beforeEach(() => {
  jest.useFakeTimers()
  jest.clearAllMocks()
  mockOnChange = () => {}
})
afterEach(() => jest.useRealTimers())

test('passes a change to the open conversation straight away', async () => {
  await subscribe(1)
  const created = {
    conversationId: 1,
    change: 'message_created',
    message: { id: 5 },
  } as ConversationChange

  act(() => mockOnChange(created))

  expect(onOpenChanged).toHaveBeenCalledWith(created)
})

test('tells only the list about changes to other conversations', async () => {
  await subscribe(1)

  change(2)
  act(() => jest.runOnlyPendingTimers())

  expect(onOpenChanged).not.toHaveBeenCalled()
  expect(onListChanged).toHaveBeenCalledWith([2])
})

test('follows the open conversation without subscribing again', async () => {
  const { rerender } = await subscribe(1)

  rerender({ id: 2 })
  change(2)

  expect(onOpenChanged).toHaveBeenCalledWith({ conversationId: 2 })
  expect(mockDisconnect).not.toHaveBeenCalled()
})

test('tells the list about changes close together in one go', async () => {
  await subscribe(1)

  change(2)
  act(() => jest.runOnlyPendingTimers())
  change(1)
  change(3)
  change(1)
  expect(onListChanged).toHaveBeenCalledTimes(1)

  act(() => jest.advanceTimersByTime(2000))

  expect(onListChanged).toHaveBeenCalledTimes(2)
  expect(onListChanged).toHaveBeenLastCalledWith([1, 3])
})

test('says when the connection comes back', async () => {
  await subscribe(1)

  act(() => mockOnReconnect())

  expect(onReconnect).toHaveBeenCalled()
})

test('unsubscribes when the page goes', async () => {
  const { unmount } = await subscribe()

  unmount()

  expect(mockDisconnect).toHaveBeenCalled()
})
