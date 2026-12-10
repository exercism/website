import { useEffect, useRef } from 'react'
import { router } from '@inertiajs/react'
import { fetchJSON } from '@/utils/fetch-json'
import { setMenuItemCount } from '@/utils/menu-item-count'
import { reportError } from '@/utils/forum/report-error'
import type { ConversationMessage } from './types'

const SAVE_DELAY_MS = 2000

/**
 * Marks other people's messages as read once they have been on screen, while
 * the tab is visible. This includes a message that arrives while the
 * conversation is open. It saves the latest one seen at most once every two
 * seconds, and then updates the unread counts in the list and the profile
 * menu. ChatMessages gives each message from someone else a data-message-id.
 */
export function ReadingTracker({
  url,
  messages,
  lastReadMessageId,
}: {
  url: string
  messages: ConversationMessage[]
  lastReadMessageId: number
}): null {
  const unreadIds = messages
    .filter((message) => !message.isOwn && message.id > lastReadMessageId)
    .map((message) => message.id)
    .join(',')
  const latestSeen = useRef(lastReadMessageId)
  const lastSaved = useRef(lastReadMessageId)

  useEffect(() => {
    if (!unreadIds || typeof IntersectionObserver === 'undefined') {
      return
    }
    let timer: ReturnType<typeof setTimeout> | null = null
    // Messages that came on screen while the tab was hidden, such as when it
    // was opened in the background. They count once the tab is shown.
    const seenWhileHidden = new Set<number>()

    const save = (reloadList: boolean) => {
      timer = null
      if (latestSeen.current <= lastSaved.current) {
        return
      }
      lastSaved.current = latestSeen.current
      fetchJSON<{ unreadConversationsCount: number }>(url, {
        method: 'PATCH',
        body: JSON.stringify({ message_id: latestSeen.current }),
      })
        .then(({ unreadConversationsCount }) => {
          setMenuItemCount('messages', unreadConversationsCount)
          if (reloadList) {
            router.reload({ only: ['conversations'] })
          }
        })
        .catch(reportError)
    }

    const read = (id: number) => {
      if (id <= latestSeen.current) {
        return
      }
      latestSeen.current = id
      timer ??= setTimeout(() => save(true), SAVE_DELAY_MS)
    }

    const seen = (entries: IntersectionObserverEntry[]) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) {
          return
        }
        const id = Number((entry.target as HTMLElement).dataset.messageId)
        if (document.visibilityState === 'visible') {
          read(id)
        } else {
          seenWhileHidden.add(id)
        }
      })
    }

    const shown = () => {
      if (document.visibilityState !== 'visible') {
        return
      }
      seenWhileHidden.forEach(read)
      seenWhileHidden.clear()
    }

    // A message is read once half of it is on screen. A message taller than
    // twice the window is never half on screen, so it is also read once it
    // reaches the middle of the window.
    const observers = [
      new IntersectionObserver(seen, { threshold: 0.5 }),
      new IntersectionObserver(seen, { rootMargin: '-50% 0px -50% 0px' }),
    ]
    document
      .querySelectorAll<HTMLElement>('[data-message-id]')
      .forEach((element) =>
        observers.forEach((observer) => observer.observe(element))
      )
    document.addEventListener('visibilitychange', shown)

    return () => {
      observers.forEach((observer) => observer.disconnect())
      document.removeEventListener('visibilitychange', shown)
      // Leaving the page: the next page loads its own list.
      if (timer) {
        clearTimeout(timer)
        save(false)
      }
    }
  }, [url, unreadIds])

  return null
}
