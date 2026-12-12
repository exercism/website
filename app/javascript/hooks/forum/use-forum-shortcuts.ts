import { useEffect, useRef, useState } from 'react'
import { router, usePage } from '@inertiajs/react'
import Mousetrap from 'mousetrap'
import { loadSetting, saveSetting } from '@/utils/forum/local-storage'
import { forumPath, threadListPath } from '@/utils/forum/urls'

const SETTING = 'forum-shortcuts'
const THREAD_LIST = 'Forum/Threads/Index'

export interface ForumShortcuts {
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
  const listUrl = useRef<string | null>(null)

  useEffect(() => setIsEnabled(loadSetting(SETTING) !== 'off'), [])

  useEffect(() => {
    if (component === THREAD_LIST) {
      listUrl.current = url
    }
  }, [component, url])

  useEffect(() => {
    // Turned off, this one still opens the modal, which turns them back on.
    bind('?', () => setIsOpen(true))

    if (isEnabled) {
      bind('j', () => selectItem(1), { repeats: true })
      bind('k', () => selectItem(-1), { repeats: true })
      bind('o', () => selectedItem()?.closest('a')?.click())
      bind('/', focusSearch)
      bind('c', () => press('new-thread'))
      bind('r', () => press('reply', selectedItem()))
      bind('shift+r', () => press('reply-to-thread'))
      bind('l', () => press('like', selectedItem()))
      bind('e', () => press('edit', selectedItem()))
      bind('q', () => press('quote'))
      bind('u', () => {
        if (component !== THREAD_LIST) {
          router.visit(listUrl.current ?? forumPath())
        }
      })
      bind('g h', () => router.visit(forumPath()))
      bind('g l', () => router.visit(threadListPath({ order: 'latest' })))
      bind('g n', () => router.visit(threadListPath({ filter: 'new' })))
      bind('g u', () => router.visit(threadListPath({ filter: 'unread' })))
      bind('g t', () => router.visit(threadListPath({ order: 'top' })))
    }

    return () => {
      Mousetrap.reset()
    }
  }, [component, isEnabled])

  return {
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
