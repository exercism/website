import React from 'react'
import { act, render } from '@testing-library/react'
import { ReadingTracker } from '@/components/conversations/ReadingTracker'
import type { ConversationMessage } from '@/components/conversations/types'
import { fetchJSON } from '@/utils/fetch-json'
import { setMenuItemCount } from '@/utils/menu-item-count'

jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
jest.mock('@/utils/menu-item-count', () => ({ setMenuItemCount: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))
const mockFetch = fetchJSON as jest.Mock

// Each IntersectionObserver the tracker makes, so a test can say which
// messages came on screen.
let observers: { callback: IntersectionObserverCallback }[] = []
class FakeObserver {
  callback: IntersectionObserverCallback
  constructor(callback: IntersectionObserverCallback) {
    this.callback = callback
    observers.push(this)
  }
  observe() {}
  disconnect() {}
}

let visibility: DocumentVisibilityState = 'visible'
const onSaved = jest.fn()

beforeEach(() => {
  jest.useFakeTimers()
  observers = []
  visibility = 'visible'
  Object.defineProperty(window, 'IntersectionObserver', {
    value: FakeObserver,
    configurable: true,
  })
  Object.defineProperty(document, 'visibilityState', {
    get: () => visibility,
    configurable: true,
  })
  mockFetch.mockReset()
  mockFetch.mockResolvedValue({ unreadCount: 1, unreadConversationsCount: 2 })
  onSaved.mockReset()
})

afterEach(() => {
  jest.useRealTimers()
})

const message = (id: number, isOwn = false) =>
  ({ id, isOwn } as ConversationMessage)

const comesOnScreen = (id: number) => {
  const target = document.createElement('li')
  target.dataset.messageId = String(id)
  act(() => {
    observers[0].callback(
      [
        {
          isIntersecting: true,
          target,
        } as unknown as IntersectionObserverEntry,
      ],
      {} as IntersectionObserver
    )
  })
}

const flush = async () => {
  await act(async () => {
    jest.advanceTimersByTime(2000)
  })
}

test('saves the latest message seen, then updates the counts', async () => {
  render(
    <ReadingTracker
      url="/api/reading"
      messages={[message(1), message(2), message(3)]}
      lastReadMessageId={1}
      onSaved={onSaved}
    />
  )

  comesOnScreen(2)
  comesOnScreen(3)
  await flush()

  expect(mockFetch).toHaveBeenCalledTimes(1)
  expect(mockFetch).toHaveBeenCalledWith('/api/reading', {
    method: 'PATCH',
    body: JSON.stringify({ message_id: 3 }),
  })
  expect(setMenuItemCount).toHaveBeenCalledWith('messages', 2)
  expect(onSaved).toHaveBeenCalledWith(1)
})

test('saves nothing until a new message is on screen', async () => {
  render(
    <ReadingTracker
      url="/api/reading"
      messages={[message(1), message(2)]}
      lastReadMessageId={1}
      onSaved={onSaved}
    />
  )

  comesOnScreen(1)
  await flush()

  expect(mockFetch).not.toHaveBeenCalled()
})

test('a message on screen in a hidden tab is read once the tab is shown', async () => {
  visibility = 'hidden'
  render(
    <ReadingTracker
      url="/api/reading"
      messages={[message(1), message(2)]}
      lastReadMessageId={1}
      onSaved={onSaved}
    />
  )

  comesOnScreen(2)
  await flush()
  expect(mockFetch).not.toHaveBeenCalled()

  visibility = 'visible'
  act(() => {
    document.dispatchEvent(new Event('visibilitychange'))
  })
  await flush()

  expect(mockFetch).toHaveBeenCalledWith('/api/reading', {
    method: 'PATCH',
    body: JSON.stringify({ message_id: 2 }),
  })
})

test('watches a message that arrives while the conversation is open', async () => {
  const { rerender } = render(
    <ReadingTracker
      url="/api/reading"
      messages={[message(1), message(2, true)]}
      lastReadMessageId={1}
      onSaved={onSaved}
    />
  )
  expect(observers).toHaveLength(0)

  rerender(
    <ReadingTracker
      url="/api/reading"
      messages={[message(1), message(2, true), message(3)]}
      lastReadMessageId={1}
      onSaved={onSaved}
    />
  )
  comesOnScreen(3)
  await flush()

  expect(mockFetch).toHaveBeenCalledWith('/api/reading', {
    method: 'PATCH',
    body: JSON.stringify({ message_id: 3 }),
  })
})

test('tries a failed save again', async () => {
  mockFetch.mockRejectedValueOnce(new Response('', { status: 429 }))
  render(
    <ReadingTracker
      url="/api/reading"
      messages={[message(1), message(2)]}
      lastReadMessageId={1}
      onSaved={onSaved}
    />
  )

  comesOnScreen(2)
  await flush()
  expect(mockFetch).toHaveBeenCalledTimes(1)
  expect(onSaved).not.toHaveBeenCalled()

  await act(async () => {
    jest.advanceTimersByTime(10000)
  })

  expect(mockFetch).toHaveBeenCalledTimes(2)
  expect(mockFetch).toHaveBeenLastCalledWith('/api/reading', {
    method: 'PATCH',
    body: JSON.stringify({ message_id: 2 }),
  })
  expect(onSaved).toHaveBeenCalledWith(1)
})
