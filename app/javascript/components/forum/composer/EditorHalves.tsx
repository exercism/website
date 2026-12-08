import React, {
  useRef,
  useState,
  type CSSProperties,
  type KeyboardEvent,
  type PointerEvent,
  type ReactNode,
} from 'react'
import {
  clampWriteWidth,
  DEFAULT_WRITE_WIDTH,
  loadWriteWidth,
  saveWriteWidth,
} from '@/utils/forum/composer-layout'
import styles from './EditorBox.module.css'

const KEYBOARD_STEP = 5

/**
 * The text and its preview. Side by side, dragging the line between them
 * resizes them, the arrow keys do the same, and a double click makes them equal.
 */
export function EditorHalves({
  write,
  preview,
}: {
  write: ReactNode
  preview: ReactNode
}) {
  // The text's share of the width, in percent.
  const [width, setWidth] = useState(loadWriteWidth)
  const root = useRef<HTMLDivElement>(null)
  const dragging = useRef(false)

  const isRtl = () =>
    root.current !== null && getComputedStyle(root.current).direction === 'rtl'

  const change = (next: number) => {
    const clamped = clampWriteWidth(next)
    setWidth(clamped)
    saveWriteWidth(clamped)
  }

  const handlePointerDown = (event: PointerEvent<HTMLDivElement>) => {
    event.preventDefault()
    event.currentTarget.setPointerCapture(event.pointerId)
    dragging.current = true
  }
  const handlePointerMove = (event: PointerEvent<HTMLDivElement>) => {
    if (!dragging.current || !root.current) {
      return
    }
    const box = root.current.getBoundingClientRect()
    const fromStart = isRtl()
      ? box.right - event.clientX
      : event.clientX - box.left
    setWidth(clampWriteWidth((fromStart / box.width) * 100))
  }
  const handlePointerUp = () => {
    dragging.current = false
    saveWriteWidth(width)
  }
  const handleKeyDown = (event: KeyboardEvent<HTMLDivElement>) => {
    if (event.key !== 'ArrowLeft' && event.key !== 'ArrowRight') {
      return
    }
    event.preventDefault()
    const widens = (event.key === 'ArrowRight') !== isRtl()
    change(width + (widens ? KEYBOARD_STEP : -KEYBOARD_STEP))
  }

  return (
    <div
      ref={root}
      className={styles.halves}
      style={{ '--write-width': `${width}%` } as CSSProperties}
    >
      <div className={styles.write}>{write}</div>
      <div
        className={styles.divider}
        role="separator"
        aria-orientation="vertical"
        aria-label="Resize the preview"
        aria-valuenow={Math.round(width)}
        tabIndex={0}
        onPointerDown={handlePointerDown}
        onPointerMove={handlePointerMove}
        onPointerUp={handlePointerUp}
        onPointerCancel={handlePointerUp}
        onDoubleClick={() => change(DEFAULT_WRITE_WIDTH)}
        onKeyDown={handleKeyDown}
      />
      <div className={styles.preview}>{preview}</div>
    </div>
  )
}
