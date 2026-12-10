import { act, renderHook } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'

jest.mock('@inertiajs/react', () => ({ router: { reload: jest.fn() } }))

const mockDisconnect = jest.fn()
let mockOnChange: (conversationId: number) => void = () => {}
jest.mock('@/channels/conversationsChannel', () => ({
  ConversationsChannel: jest.fn().mockImplementation((onChange) => {
    mockOnChange = onChange
    return { disconnect: mockDisconnect }
  }),
}))

const reload = router.reload as jest.Mock

// Waits for the channel's module to load.
const subscribe = async (openId?: number) => {
  const view = renderHook(({ id }) => useConversationUpdates(id), {
    initialProps: { id: openId },
  })
  await act(() => Promise.resolve())
  return view
}

const change = (conversationId: number) =>
  act(() => {
    mockOnChange(conversationId)
    jest.runOnlyPendingTimers()
  })

beforeEach(() => {
  jest.useFakeTimers()
  jest.clearAllMocks()
  mockOnChange = () => {}
})
afterEach(() => jest.useRealTimers())

test('reloads the list when another conversation changes', async () => {
  await subscribe(1)

  change(2)

  expect(reload).toHaveBeenCalledWith({ only: ['conversations'] })
})

test('reloads the list and the messages when the open conversation changes', async () => {
  await subscribe(1)

  change(1)

  expect(reload).toHaveBeenCalledWith({ only: ['conversations', 'messages'] })
})

test('follows the open conversation without subscribing again', async () => {
  const { rerender } = await subscribe(1)

  rerender({ id: 2 })
  change(2)

  expect(reload).toHaveBeenCalledWith({ only: ['conversations', 'messages'] })
  expect(mockDisconnect).not.toHaveBeenCalled()
})

test('makes one reload for changes close together', async () => {
  await subscribe(1)

  change(2)
  act(() => {
    mockOnChange(1)
    mockOnChange(3)
  })
  expect(reload).toHaveBeenCalledTimes(1)

  act(() => jest.advanceTimersByTime(1000))

  expect(reload).toHaveBeenCalledTimes(2)
  expect(reload).toHaveBeenLastCalledWith({
    only: ['conversations', 'messages'],
  })
})

test('unsubscribes when the page goes', async () => {
  const { unmount } = await subscribe()

  unmount()

  expect(mockDisconnect).toHaveBeenCalled()
})
