import React, {
  useEffect,
  useRef,
  useState,
  type CSSProperties,
  type KeyboardEvent,
  type PointerEvent,
} from 'react'
import {
  clampDockHeight,
  loadDockHeight,
  saveDockHeight,
} from '@/utils/forum/dock-height'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { Composer } from './Composer'
import styles from './ReplyDock.module.css'

const KEYBOARD_STEP = 40

/**
 * The reply composer, docked to the bottom of the screen so the reader can keep
 * scrolling the thread while writing. The forum layout renders it, so it stays
 * open across forum pages. Dragging the top edge resizes it. On phones it takes
 * the whole screen. A spacer the same height as the dock sits at the end of the
 * page, so the last post can scroll above it.
 */
export function ReplyDock() {
  const target = useReplyDock((state) => state.target)
  const draft = useReplyDock((state) => state.draft)
  const quote = useReplyDock((state) => state.quote)
  const close = useReplyDock((state) => state.close)
  const [height, setHeight] = useState<number | null>(null)
  const dragging = useRef(false)

  useEffect(() => {
    if (target && height === null) {
      setHeight(loadDockHeight(window.innerHeight))
    }
  }, [target, height])

  if (!target || height === null) {
    return null
  }

  const resizeTo = (next: number) =>
    setHeight(clampDockHeight(next, window.innerHeight))

  const handlePointerDown = (event: PointerEvent<HTMLDivElement>) => {
    event.preventDefault()
    event.currentTarget.setPointerCapture(event.pointerId)
    dragging.current = true
  }
  const handlePointerMove = (event: PointerEvent<HTMLDivElement>) => {
    if (dragging.current) {
      resizeTo(window.innerHeight - event.clientY)
    }
  }
  const handlePointerUp = () => {
    dragging.current = false
    saveDockHeight(height)
  }
  const handleKeyDown = (event: KeyboardEvent<HTMLDivElement>) => {
    const step =
      event.key === 'ArrowUp'
        ? KEYBOARD_STEP
        : event.key === 'ArrowDown'
        ? -KEYBOARD_STEP
        : 0
    if (step !== 0) {
      event.preventDefault()
      const next = clampDockHeight(height + step, window.innerHeight)
      setHeight(next)
      saveDockHeight(next)
    }
  }

  const heightStyle = { '--dock-height': `${height}px` } as CSSProperties

  return (
    <>
      <div className={styles.spacer} style={heightStyle} aria-hidden="true" />
      <section
        className={styles.dock}
        style={heightStyle}
        aria-label="Reply composer"
      >
        <div
          className={styles.handle}
          role="separator"
          aria-orientation="horizontal"
          aria-label="Resize the composer"
          aria-valuenow={Math.round(height)}
          tabIndex={0}
          onPointerDown={handlePointerDown}
          onPointerMove={handlePointerMove}
          onPointerUp={handlePointerUp}
          onPointerCancel={handlePointerUp}
          onKeyDown={handleKeyDown}
        >
          <span className={styles.grip} />
        </div>
        <div className={styles.body}>
          {draft === undefined ? (
            <LoadingSpinner label="Loading draft" />
          ) : (
            <Composer
              key={target.thread.id}
              target={{
                kind: 'reply',
                thread: target.thread,
                replyTo: target.replyTo,
              }}
              draft={draft}
              quote={quote}
              variant="docked"
              onClose={close}
              onPublished={close}
            />
          )}
        </div>
      </section>
    </>
  )
}
