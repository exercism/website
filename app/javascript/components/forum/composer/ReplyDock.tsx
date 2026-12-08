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
import {
  confirmLosingEdit,
  useReplyDock,
  type ReplyDockTarget,
} from '@/hooks/forum/use-reply-dock'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { Composer, type ComposerTarget } from './Composer'
import styles from './ReplyDock.module.css'

const KEYBOARD_STEP = 40

/**
 * The composer for replies and edits, docked to the bottom of the screen so the reader can keep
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
  const hasUnsavedEdit = useReplyDock((state) => state.hasUnsavedEdit)
  const [height, setHeight] = useState<number | null>(null)
  const dragging = useRef(false)

  useEffect(() => {
    if (target && height === null) {
      setHeight(loadDockHeight(window.innerHeight))
    }
  }, [target, height])

  // A window that gets shorter would leave the dock taller than the screen.
  useEffect(() => {
    const fit = () =>
      setHeight((current) =>
        current === null ? null : clampDockHeight(current, window.innerHeight)
      )
    window.addEventListener('resize', fit)
    return () => window.removeEventListener('resize', fit)
  }, [])

  // An edit has no draft, so the browser asks before the page closes. The dock
  // stays open on the forum's other pages.
  useEffect(() => {
    if (!hasUnsavedEdit) {
      return
    }
    const ask = (event: BeforeUnloadEvent) => event.preventDefault()
    window.addEventListener('beforeunload', ask)
    return () => window.removeEventListener('beforeunload', ask)
  }, [hasUnsavedEdit])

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
        aria-label={target.edit ? 'Edit post' : 'Reply composer'}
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
              key={target.edit ? `edit-${target.edit.id}` : target.thread.id}
              target={composerTarget(target)}
              draft={draft}
              quote={quote}
              variant="docked"
              onClose={() => confirmLosingEdit() && close()}
              onUnsavedEdit={(hasUnsavedEdit) =>
                useReplyDock.setState({ hasUnsavedEdit })
              }
              onPublished={close}
            />
          )}
        </div>
      </section>
    </>
  )
}

function composerTarget({
  thread,
  replyTo,
  edit,
}: ReplyDockTarget): ComposerTarget {
  return edit
    ? {
        kind: 'edit',
        thread,
        post: { id: edit.id, number: edit.number },
        initialMarkdown: edit.initialMarkdown,
      }
    : { kind: 'reply', thread, replyTo }
}
