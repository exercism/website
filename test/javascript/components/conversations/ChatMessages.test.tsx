import React from 'react'
import { act, render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { ChatMessages } from '@/components/conversations/ChatMessages'
import type { ConversationMessage } from '@/components/conversations/types'
import { copy, person } from './copy'

// The IntersectionObserver for the top of the messages, so a test can say
// when the reader reaches it.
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

const scrollTo = jest.fn()
const scrollBy = jest.fn()
let scrollY = 0

beforeEach(() => {
  observers = []
  scrollY = 0
  scrollTo.mockReset()
  scrollBy.mockReset()
  Object.defineProperty(window, 'IntersectionObserver', {
    value: FakeObserver,
    configurable: true,
  })
  Object.defineProperty(window, 'scrollY', {
    get: () => scrollY,
    configurable: true,
  })
  Object.defineProperty(document.documentElement, 'scrollHeight', {
    value: 5000,
    configurable: true,
  })
  window.scrollTo = scrollTo
  window.scrollBy = scrollBy
})

const message = (id: number, isOwn = false) =>
  ({
    id,
    author: person(isOwn ? 'me' : 'bob'),
    contentMarkdown: null,
    contentHtml: `<p>Message ${id}</p>`,
    createdAt: '2026-12-09T10:00:00Z',
    editedAt: null,
    isOwn,
    links: null,
  } as ConversationMessage)

const chat = (
  messages: ConversationMessage[],
  props: Partial<React.ComponentProps<typeof ChatMessages>> = {}
) => (
  <ChatMessages
    messages={messages}
    hasEarlier={false}
    onLoadEarlier={() => Promise.resolve()}
    onLoadAllEarlier={() => Promise.resolve()}
    copy={copy}
    header={<p>Header</p>}
    footer={<p>Footer</p>}
    empty={<p>Empty</p>}
    renderMessage={(m) => <p>Message {m.id}</p>}
    {...props}
  />
)

// The reader scrolls to a place on the page.
const scrollToY = (y: number) =>
  act(() => {
    scrollY = y
    window.dispatchEvent(new Event('scroll'))
  })

const reachTop = () =>
  act(() => {
    observers[observers.length - 1].callback(
      [{ isIntersecting: true } as IntersectionObserverEntry],
      {} as IntersectionObserver
    )
  })

test('opens at the latest message', () => {
  render(chat([message(1), message(2)]))

  expect(scrollTo).toHaveBeenCalledWith({ top: 5000, behavior: 'auto' })
})

test('reaching the top loads the earlier messages, under a spinner', async () => {
  let finish: () => void = () => {}
  const onLoadEarlier = jest.fn(
    () => new Promise<void>((resolve) => (finish = resolve))
  )
  const { rerender } = render(
    chat([message(3), message(4)], { hasEarlier: true, onLoadEarlier })
  )

  reachTop()

  expect(onLoadEarlier).toHaveBeenCalledTimes(1)
  expect(screen.getByText(copy.loadingEarlier)).toBeInTheDocument()

  rerender(
    chat([message(1), message(2), message(3), message(4)], {
      hasEarlier: false,
      onLoadEarlier,
    })
  )
  await act(async () => finish())

  expect(screen.queryByText(copy.loadingEarlier)).not.toBeInTheDocument()
  expect(screen.getAllByRole('listitem')).toHaveLength(4)
  // The reader stays where they were.
  expect(scrollBy).toHaveBeenCalled()
})

test('has nothing to load when there are no earlier messages', () => {
  render(chat([message(1)]))

  expect(observers).toHaveLength(0)
})

test('a message that arrives while the reader is further up leaves them there', () => {
  const { rerender } = render(chat([message(1)]))
  scrollToY(1000)
  scrollTo.mockReset()

  rerender(chat([message(1), message(2)]))

  expect(scrollTo).not.toHaveBeenCalled()
  expect(
    screen.getByRole('button', { name: `${copy.jumpToLatest} ↓` })
  ).toBeInTheDocument()
})

test('a message that arrives while the reader is at the bottom comes into view', () => {
  const { rerender } = render(chat([message(1)]))
  scrollToY(5000 - window.innerHeight)
  scrollTo.mockReset()

  rerender(chat([message(1), message(2)]))

  expect(scrollTo).toHaveBeenCalledWith({ top: 5000, behavior: 'smooth' })
})

test("the reader's own message comes into view wherever they are", () => {
  const { rerender } = render(chat([message(1)]))
  scrollToY(1000)
  scrollTo.mockReset()

  rerender(chat([message(1), message(2, true)]))

  expect(scrollTo).toHaveBeenCalledWith({ top: 5000, behavior: 'smooth' })
})

test('Jump to top loads every earlier message', async () => {
  const onLoadAllEarlier = jest.fn(() => Promise.resolve())
  scrollY = 3000
  render(chat([message(3), message(4)], { hasEarlier: true, onLoadAllEarlier }))

  scrollToY(2000)
  await userEvent.click(
    screen.getByRole('button', { name: `${copy.jumpToTop} ↑` })
  )

  expect(onLoadAllEarlier).toHaveBeenCalled()
})
