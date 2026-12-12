import { act, renderHook } from '@testing-library/react'
import { useHeldThreads } from '@/hooks/forum/use-held-threads'
import type { ForumThreadSummary, ThreadStates } from '@/components/forum/types'

type Listener = (event: { detail: Record<string, unknown> }) => void

let mockUrl = '/forum'
let mockListeners: Record<string, Listener> = {}
jest.mock('@inertiajs/react', () => ({
  usePage: () => ({ url: mockUrl }),
  router: {
    on: (name: string, callback: Listener) => {
      mockListeners[name] = callback
      return () => undefined
    },
  },
}))

const thread = (
  id: number,
  day: number,
  extra: Partial<ForumThreadSummary> = {}
) =>
  ({
    id,
    lastPostedAt: `2026-12-${day}T10:00:00Z`,
    postsCount: 1,
    ...extra,
  } as ForumThreadSummary)

const states = (unread: Record<number, number>) =>
  Object.fromEntries(
    Object.entries(unread).map(([id, unreadCount]) => [id, { unreadCount }])
  ) as unknown as ThreadStates

const start = [thread(3, 13), thread(2, 12), thread(1, 11)]

function renderList(threads = start, threadStates = states({ 1: 0 })) {
  const view = renderHook(
    (props: { threads: ForumThreadSummary[]; threadStates: ThreadStates }) =>
      useHeldThreads(props.threads, props.threadStates),
    { initialProps: { threads, threadStates } }
  )
  return {
    ...view,
    ids: () => view.result.current.threads.map(({ id }) => id),
    refresh: (next: ForumThreadSummary[], nextStates = states({})) =>
      view.rerender({ threads: next, threadStates: nextStates }),
  }
}

describe('useHeldThreads', () => {
  beforeEach(() => {
    mockUrl = '/forum'
    mockListeners = {}
  })

  it('updates the rows in place when the order is the same', () => {
    const view = renderList()

    view.refresh(
      [thread(3, 14, { postsCount: 2 }), start[1], start[2]],
      states({ 3: 1 })
    )

    expect(view.result.current.threads[0].postsCount).toBe(2)
    expect(view.result.current.states[3].unreadCount).toBe(1)
    expect(view.result.current.hasChanged).toBe(false)
  })

  it('keeps the rows where they are when the order changes, and applies it when asked', () => {
    const view = renderList()

    // Thread 1 has a reply, and thread 4 is new.
    const updated = thread(1, 14, { postsCount: 5 })
    view.refresh([thread(4, 15), updated, start[0], start[1]], states({ 1: 4 }))

    expect(view.ids()).toEqual([3, 2, 1])
    expect(view.result.current.threads[2].postsCount).toBe(5)
    expect(view.result.current.states[1].unreadCount).toBe(4)
    expect(view.result.current.hasChanged).toBe(true)
    expect(view.result.current.changedCount).toBe(2)

    act(() => view.result.current.apply())

    expect(view.ids()).toEqual([4, 1, 3, 2])
    expect(view.result.current.hasChanged).toBe(false)
  })

  it('counts nothing new when a thread is deleted and an older one takes its place', () => {
    const view = renderList()

    view.refresh([start[0], start[2], thread(9, 10)])

    expect(view.ids()).toEqual([3, 2, 1])
    expect(view.result.current.hasChanged).toBe(true)
    expect(view.result.current.changedCount).toBe(0)
  })

  it('shows threads at once in a list that was empty', () => {
    const view = renderList([])

    view.refresh(start)

    expect(view.ids()).toEqual([3, 2, 1])
  })

  it('shows another list at once', () => {
    const view = renderList()

    mockUrl = '/forum?page=2'
    view.refresh([thread(8, 10)])

    expect(view.ids()).toEqual([8])
    expect(view.result.current.hasChanged).toBe(false)
  })

  it('shows the same list at once when the reader visits it again, and not when a live refresh does', () => {
    const view = renderList()
    const next = [thread(4, 15), ...start]
    const succeed = (visitId: string) =>
      act(() =>
        mockListeners.success({
          detail: {
            visitId,
            page: {
              url: '/forum',
              props: { threads: { results: next }, threadStates: {} },
            },
          },
        })
      )

    mockListeners.start({ detail: { visit: { id: 'live', async: true } } })
    view.refresh(next)
    succeed('live')
    expect(view.ids()).toEqual([3, 2, 1])

    mockListeners.start({ detail: { visit: { id: 'click', async: false } } })
    succeed('click')
    expect(view.ids()).toEqual([4, 3, 2, 1])
  })
})
