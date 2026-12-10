import React, {
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type ReactNode,
} from 'react'
import type { ConversationMessage, ConversationsCopy } from './types'
import styles from './Conversations.module.css'

// How many messages show at first, and how many more each time the reader
// reaches the top.
const PAGE = 50
// How far from the bottom counts as reading the latest messages, and from the
// top as reading the first.
const NEAR_BOTTOM = 200
const NEAR_TOP = 200

/**
 * A conversation as a chat that scrolls with the page. Its header sticks to
 * the top of the screen and the reply box to the bottom, and the messages
 * move between them. It opens on the first new message, or on the latest one.
 * Older messages load, 50 at a time, when the reader scrolls to the top or
 * presses Load earlier messages, and the messages they were reading stay
 * where they were. Jump to latest shows once they scroll away from the
 * bottom, and Jump to top while they scroll up, away from the first message.
 * A message they send scrolls into view.
 *
 * TODO: The page has every message today. With a server that sends the latest
 * page, and older ones on request, this would ask for them in place of
 * showing more of what it has.
 */
export function ChatMessages({
  messages,
  firstNewId,
  copy,
  header,
  footer,
  empty,
  renderMessage,
}: {
  messages: ConversationMessage[]
  firstNewId?: number
  copy: ConversationsCopy
  // Stuck to the top of the screen.
  header: ReactNode
  // Stuck to the bottom of the screen.
  footer: ReactNode
  // In place of the messages, when there are none.
  empty: ReactNode
  renderMessage: (message: ConversationMessage) => ReactNode
}): JSX.Element {
  const top = useRef<HTMLDivElement>(null)
  const head = useRef<HTMLDivElement>(null)
  const list = useRef<HTMLOListElement>(null)
  // Enough to include the first new message, with a few before it.
  const [shown, setShown] = useState(() => {
    const firstNew = messages.findIndex(({ id }) => id === firstNewId)
    return firstNew === -1
      ? PAGE
      : Math.max(PAGE, messages.length - firstNew + 5)
  })
  const [isAwayFromLatest, setIsAwayFromLatest] = useState(false)
  const [isAwayFromTop, setIsAwayFromTop] = useState(false)
  // The page's height before older messages were added, to keep the
  // reader's place.
  const heightBefore = useRef<number | null>(null)
  // Set by Jump to top, which scrolls once every message is in place.
  const jumpsToTop = useRef(false)
  const lastCount = useRef(messages.length)
  const lastScrollY = useRef(0)
  // Whether the reader is at the latest message. While they are, the page
  // stays at the bottom as it grows, for example as avatars and fonts load.
  const isAtLatest = useRef(firstNewId === undefined)
  const root = useRef<HTMLDivElement>(null)

  const visible = messages.slice(Math.max(0, messages.length - shown))
  const hasEarlier = visible.length < messages.length

  const pageHeight = () => document.documentElement.scrollHeight

  const scrollToLatest = (smooth = false) =>
    window.scrollTo({
      top: pageHeight(),
      behavior: smooth ? 'smooth' : 'auto',
    })

  // Puts the first message just under the header.
  const scrollToFirst = () => {
    const first = list.current?.firstElementChild
    if (!first) return
    window.scrollTo({ top: offsetUnderHeader(first) })
  }

  const offsetUnderHeader = (element: Element) =>
    element.getBoundingClientRect().top +
    window.scrollY -
    (head.current?.offsetHeight ?? 0) -
    16

  // Opening the conversation: the first new message just under the header,
  // or the latest at the bottom.
  useLayoutEffect(() => {
    const firstNew = list.current?.querySelector('[data-first-new]')
    if (firstNew) {
      window.scrollTo({ top: offsetUnderHeader(firstNew) })
    } else {
      scrollToLatest()
    }
    lastScrollY.current = window.scrollY
    // Only when the conversation opens.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // Older messages were added above: keep the reader's place, unless they
  // asked for the top.
  useLayoutEffect(() => {
    if (jumpsToTop.current) {
      jumpsToTop.current = false
      heightBefore.current = null
      scrollToFirst()
    } else if (heightBefore.current !== null) {
      window.scrollBy(0, pageHeight() - heightBefore.current)
      heightBefore.current = null
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [shown])

  // A message sent here, or arriving, at the bottom: show it.
  useEffect(() => {
    if (messages.length > lastCount.current) {
      setShown((current) => current + (messages.length - lastCount.current))
      scrollToLatest(true)
    }
    lastCount.current = messages.length
    // scrollToLatest is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [messages.length])

  useEffect(() => {
    const element = root.current
    if (!element || typeof ResizeObserver === 'undefined') return
    const observer = new ResizeObserver(() => {
      if (isAtLatest.current) scrollToLatest()
    })
    observer.observe(element)
    return () => observer.disconnect()
    // scrollToLatest is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const showEarlier = () => {
    if (!hasEarlier) return
    heightBefore.current = pageHeight()
    setShown((current) => current + PAGE)
  }

  // Reaching the top loads the earlier messages.
  useEffect(() => {
    const sentinel = top.current
    if (!sentinel || !hasEarlier || typeof IntersectionObserver === 'undefined')
      return
    const observer = new IntersectionObserver(
      ([entry]) => entry.isIntersecting && showEarlier()
    )
    observer.observe(sentinel)
    return () => observer.disconnect()
    // showEarlier is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [hasEarlier, shown])

  useEffect(() => {
    const handleScroll = () => {
      const fromBottom = pageHeight() - window.scrollY - window.innerHeight
      setIsAwayFromLatest(fromBottom > NEAR_BOTTOM)
      isAtLatest.current = fromBottom < 4
      // Only while they scroll up, and not near the first message already.
      const isScrollingUp = window.scrollY < lastScrollY.current
      lastScrollY.current = window.scrollY
      const first = list.current?.firstElementChild
      const firstIsFar =
        hasEarlier ||
        (first !== null &&
          first !== undefined &&
          window.scrollY - offsetUnderHeader(first) > NEAR_TOP)
      setIsAwayFromTop(isScrollingUp && firstIsFar)
    }
    window.addEventListener('scroll', handleScroll, { passive: true })
    return () => window.removeEventListener('scroll', handleScroll)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [hasEarlier])

  const jumpToTop = () => {
    if (hasEarlier) {
      jumpsToTop.current = true
      setShown(messages.length)
    } else {
      const first = list.current?.firstElementChild
      if (first)
        window.scrollTo({ top: offsetUnderHeader(first), behavior: 'smooth' })
    }
  }

  return (
    <div className={styles.chat} ref={root}>
      <div className={styles.chatHead} ref={head}>
        <div className={styles.chatHeadCard}>{header}</div>
        {isAwayFromTop ? (
          <button
            type="button"
            className={styles.jumpToTop}
            onClick={jumpToTop}
          >
            {copy.jumpToTop} ↑
          </button>
        ) : null}
      </div>
      <div className={styles.chatBody}>
        {hasEarlier ? (
          <div ref={top} className={styles.earlier}>
            <button
              type="button"
              className="btn-default btn-xs"
              onClick={showEarlier}
            >
              {copy.loadEarlier}
            </button>
          </div>
        ) : null}
        {messages.length === 0 ? (
          empty
        ) : (
          <ol className={styles.messages} ref={list}>
            {visible.map((message) => (
              <li
                key={message.id}
                data-first-new={message.id === firstNewId || undefined}
                // ReadingTracker watches other people's messages.
                data-message-id={message.isOwn ? undefined : message.id}
              >
                {message.id === firstNewId ? (
                  <div className={styles.newMarker}>{copy.newMessages}</div>
                ) : null}
                {renderMessage(message)}
              </li>
            ))}
          </ol>
        )}
      </div>
      <div
        className={styles.chatFoot}
        // The reply box grows upwards when it is clicked into. If the reader
        // was at the latest message, it stays in view above the box.
        onFocus={() => {
          if (!isAtLatest.current) return
          window.setTimeout(() => scrollToLatest(), 200)
        }}
      >
        {isAwayFromLatest ? (
          <button
            type="button"
            className={styles.jumpToLatest}
            onClick={() => scrollToLatest(true)}
          >
            {copy.jumpToLatest} ↓
          </button>
        ) : null}
        <div className={styles.chatFootCard}>{footer}</div>
      </div>
    </div>
  )
}
