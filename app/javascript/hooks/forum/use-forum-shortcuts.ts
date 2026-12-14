import { useEffect, useRef, useState } from 'react'
import { router, usePage } from '@inertiajs/react'
import Mousetrap from 'mousetrap'
import { loadSetting, saveSetting } from '@/utils/forum/local-storage'
import { forumPath, threadListPath } from '@/utils/forum/urls'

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
  const { component, url } = usePage()
  const [isOpen, setIsOpen] = useState(false)
  const [isEnabled, setIsEnabled] = useState(true)
  const [isGoPending, setIsGoPending] = useState(false)
  const listUrl = useRef<string | null>(null)

  useEffect(() => setIsEnabled(loadSetting(SETTING) !== 'off'), [])

  useEffect(() => {
    if (component === THREAD_LIST) {
      listUrl.current = url
    }
  }, [component, url])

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
      bind('j', () => selectItem(1), { repeats: true })
      bind('k', () => selectItem(-1), { repeats: true })
      bind('o', () => selectedItem()?.closest('a')?.click())
      bind('/', focusSearch)
      bind('c', () => press('new-thread'))
      bind('r', () => press('reply', selectedItem()))
      bind('shift+r', () => press('reply-to-thread'))
      bind('l', () => (goTo('l') ? null : press('like', selectedItem())))
      bind('e', () => press('edit', selectedItem()))
      bind('q', () => press('quote'))
      bind('u', () => {
        if (goTo('u')) {
          return
        }
        if (component !== THREAD_LIST) {
          router.visit(listUrl.current ?? forumPath())
        }
      })
      // g, then within two seconds h, l, n, u or t. l and u do their own job
      // unless g came first.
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
  // Whether the key went somewhere, which it only does straight after g.
  function goTo(key: keyof typeof GO_PLACES): boolean {
    if (!isGoPendingRef.current) {
      return false
    }
    endGo()
    router.visit(GO_PLACES[key]())
    return true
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
