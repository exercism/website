import { useEffect, useRef, useState } from 'react'
import { router, usePage } from '@inertiajs/react'
import Mousetrap from 'mousetrap'
import type {
  ForumSharedProps,
  PaginationMeta,
  ThreadsIndexProps,
  ThreadsShowProps,
} from '@/components/forum/types'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'
import { fetchReading } from '@/utils/forum/api'
import { requestEditorFocus } from '@/utils/forum/editor-focus'
import { jumpToPost } from '@/utils/forum/jump-to-post'
import { loadSetting, saveSetting } from '@/utils/forum/local-storage'
import { reportError } from '@/utils/forum/report-error'
import {
  forumPath,
  threadListPath,
  threadPath,
  threadRowPath,
} from '@/utils/forum/urls'

const SETTING = 'forum-shortcuts'
// The forum menu (ForumMenu) asks for the list with this event.
const OPEN_EVENT = 'forum:open-shortcuts'

export function openShortcutsList(): void {
  window.dispatchEvent(new Event(OPEN_EVENT))
}
const GO_WAIT_MS = 2000
// Where g, then each key, goes.
const GO_PLACES = {
  h: () => forumPath(),
  l: () => threadListPath({ order: 'latest' }),
  n: () => threadListPath({ filter: 'new' }),
  u: () => threadListPath({ filter: 'unread' }),
  t: () => threadListPath({ order: 'top' }),
}
const THREAD_LIST = 'Forum/Threads/Index'

type PageProps = Partial<ThreadsIndexProps & ThreadsShowProps> &
  ForumSharedProps &
  Record<string, unknown>

// Where each thread in the last list opens, in the list's order.
interface LastList {
  url: string
  threads: { id: number; path: string }[]
}

interface ThreadPage {
  thread: { id: number; slug: string }
  meta: PaginationMeta
}

export interface ForumShortcuts {
  // Whether g was just pressed, so a hint can say which keys come next.
  isGoPending: boolean
  isOpen: boolean
  onClose: () => void
  isEnabled: boolean
  onToggle: (isEnabled: boolean) => void
}

/**
 * The forum's keyboard shortcuts, with the same keys as Discourse. A thread row
 * or post is marked with `data-shortcut-item`, and is selected when it has the
 * focus. The shortcuts press the page's own buttons, marked with
 * `data-shortcut`, so a button that isn't there does nothing.
 */
export function useForumShortcuts(): ForumShortcuts {
  const { component, url, props } = usePage<PageProps>()
  const [isOpen, setIsOpen] = useState(false)
  const [isEnabled, setIsEnabled] = useState(true)
  const [isGoPending, setIsGoPending] = useState(false)
  const lastList = useRef<LastList | null>(null)
  // The thread on screen, for g j, g k and Shift+l.
  const threadPage = useRef<ThreadPage | null>(null)
  const isSignedIn = useRef(false)

  useEffect(() => setIsEnabled(loadSetting(SETTING) !== 'off'), [])

  const { threads, threadStates, thread, posts, viewer } = props
  useEffect(() => {
    if (component === THREAD_LIST && threads) {
      lastList.current = {
        url,
        threads: threads.results.map((listed) => ({
          id: listed.id,
          path: threadRowPath(listed, threadStates?.[listed.id]),
        })),
      }
    }
    threadPage.current =
      component !== THREAD_LIST && thread && posts
        ? { thread, meta: posts.meta }
        : null
    isSignedIn.current = !!viewer
  }, [component, url, threads, threadStates, thread, posts, viewer])

  useEffect(() => {
    const open = () => setIsOpen(true)
    window.addEventListener(OPEN_EVENT, open)
    return () => window.removeEventListener(OPEN_EVENT, open)
  }, [])

  useEffect(() => {
    // Turned off, every shortcut is off, ? too (WCAG 2.1.4). The Keyboard
    // shortcuts link opens the list, which turns them back on.
    if (isEnabled) {
      bind('?', () => setIsOpen(true))
      bind('j', () => goTo('j') || selectItem(1), { repeats: true })
      bind('k', () => goTo('k') || selectItem(-1), { repeats: true })
      bind('o', () => selectedItem()?.closest('a')?.click())
      bind('/', focusSearch)
      bind('.', () => press('show-new'))
      bind('c', () => press('new-thread'))
      bind('r', () => press('reply', selectedItem()))
      bind('shift+r', () => press('reply-to-thread'))
      bind('shift+c', focusReplyDock)
      bind('shift+l', goToFirstUnread)
      bind('l', () => (goTo('l') ? null : press('like', selectedItem())))
      bind('e', () => press('edit', selectedItem()))
      bind('q', () => press('quote'))
      bind('u', () => {
        if (goTo('u')) {
          return
        }
        if (component !== THREAD_LIST) {
          router.visit(lastList.current?.url ?? forumPath())
        }
      })
      // g, then within two seconds h, l, n, u, t, j or k. l, u, j and k do
      // their own job unless g came first.
      bind('g', startGo)
      bind('h', () => goTo('h'))
      bind('n', () => goTo('n'))
      bind('t', () => goTo('t'))
    }

    return () => {
      Mousetrap.reset()
    }
  }, [component, isEnabled])

  // After g, the next key has two seconds, while the hint shows. Any other
  // key ends the wait.
  const goTimer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined)
  const isGoPendingRef = useRef(false)
  const endGo = () => {
    clearTimeout(goTimer.current)
    isGoPendingRef.current = false
    setIsGoPending(false)
  }
  function startGo() {
    clearTimeout(goTimer.current)
    isGoPendingRef.current = true
    setIsGoPending(true)
    goTimer.current = setTimeout(endGo, GO_WAIT_MS)
  }
  // Whether the key was for g, which it only is straight after g. g j and g k
  // go nowhere if the reader hasn't opened a thread list.
  function goTo(key: keyof typeof GO_PLACES | 'j' | 'k'): boolean {
    if (!isGoPendingRef.current) {
      return false
    }
    endGo()
    const path =
      key === 'j'
        ? threadBeside(1)
        : key === 'k'
        ? threadBeside(-1)
        : GO_PLACES[key]()
    if (path) {
      router.visit(path)
    }
    return true
  }
  // As on Discourse, a thread that isn't in the list goes to the list's first
  // thread.
  function threadBeside(step: 1 | -1): string | null {
    const list = lastList.current
    if (!list) {
      return null
    }
    const index = list.threads.findIndex(
      ({ id }) => id === threadPage.current?.thread.id
    )
    return (
      (index === -1 ? list.threads[0] : list.threads[index + step])?.path ??
      null
    )
  }
  function goToFirstUnread() {
    const page = threadPage.current
    if (!page || !isSignedIn.current) {
      return
    }
    fetchReading(page.thread.id)
      .then((lastRead) => showFirstUnread(page, lastRead))
      .catch(reportError)
  }
  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key !== 'g' && event.key !== 'Shift') {
        // The key's own binding runs after this, so it still sees g.
        setTimeout(endGo)
      }
    }
    document.addEventListener('keydown', onKeyDown)
    return () => {
      document.removeEventListener('keydown', onKeyDown)
      clearTimeout(goTimer.current)
    }
  }, [])

  return {
    isGoPending,
    isOpen,
    onClose: () => setIsOpen(false),
    isEnabled,
    onToggle: (next) => {
      setIsEnabled(next)
      saveSetting(SETTING, next ? 'on' : 'off')
    },
  }
}

// Mousetrap ignores keys typed in a field.
function bind(
  keys: string,
  action: () => void,
  { repeats = false }: { repeats?: boolean } = {}
): void {
  Mousetrap.bind(keys, (event) => {
    if (isInComposer(event.target) || isModalOpen()) {
      return
    }
    if (repeats || !event.repeat) {
      action()
    }
    return false
  })
}

function isInComposer(target: EventTarget | null): boolean {
  return (
    target instanceof Element &&
    target.closest('[data-reply-dock], [data-composer]') !== null
  )
}

function isModalOpen(): boolean {
  return document.querySelector('[aria-modal="true"]') !== null
}

function selectedItem(): HTMLElement | null {
  return (
    document.activeElement?.closest<HTMLElement>('[data-shortcut-item]') ?? null
  )
}

// With nothing selected, it starts from what is on the screen.
function selectItem(step: 1 | -1): void {
  const items = [
    ...document.querySelectorAll<HTMLElement>('[data-shortcut-item]'),
  ]
  const selected = selectedItem()
  const isBelowTop = (item: HTMLElement) =>
    item.getBoundingClientRect().top >= 0
  const next = selected
    ? items[items.indexOf(selected) + step]
    : step === 1
    ? items.find(isBelowTop)
    : items.findLast((item) => !isBelowTop(item))

  next?.focus({ preventScroll: true })
  // A post can be taller than the screen, so it is read from its top.
  next?.scrollIntoView({ block: next.matches('a') ? 'nearest' : 'start' })
}

// The first unread post can be on another page of the thread. Once everything
// is read, it shows the last post.
function showFirstUnread({ thread, meta }: ThreadPage, lastRead: number): void {
  const numbers = [
    ...document.querySelectorAll<HTMLElement>('article[data-post-number]'),
  ].map((post) => Number(post.dataset.postNumber))
  const next = numbers.find((number) => number > lastRead)
  const isThisPage =
    next !== undefined && (meta.currentPage === 1 || numbers[0] <= lastRead + 1)
  const isAllRead = next === undefined && meta.currentPage >= meta.totalPages
  const number = isThisPage ? next : isAllRead ? numbers.at(-1) : undefined

  if (number === undefined) {
    router.visit(threadPath(thread, lastRead + 1))
  } else if (jumpToPost(number)) {
    document.getElementById(`post-${number}`)?.focus({ preventScroll: true })
  }
}

// Shift+c, as on Discourse, goes back to a reply that is open in the dock.
function focusReplyDock(): void {
  useReplyDock.setState({ isMinimised: false })
  requestEditorFocus(document.querySelector('[data-reply-dock]'))
}

function press(shortcut: string, within: ParentNode | null = document): void {
  within?.querySelector<HTMLElement>(`[data-shortcut="${shortcut}"]`)?.click()
}

// The thread list has a second box for phones. Only the box on show takes the
// focus.
function focusSearch(): void {
  document
    .querySelectorAll<HTMLElement>('[data-shortcut="search"]')
    .forEach((box) => box.focus())
}
