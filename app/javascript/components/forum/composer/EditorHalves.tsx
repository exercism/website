import React, {
  useRef,
  useState,
  type CSSProperties,
  type ReactNode,
} from 'react'
import { useDragResize } from '@/hooks/forum/use-drag-resize'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import {
  clampWriteWidth,
  DEFAULT_WRITE_WIDTH,
  loadWriteWidth,
  saveWriteWidth,
} from '@/utils/forum/composer-layout'
import styles from './EditorHalves.module.css'

const KEYBOARD_STEP = 5

/**
 * The text and its preview. Side by side, dragging the line between them
 * resizes them, the arrow keys do the same, and a double click makes them equal.
 */
export function EditorHalves({
  write,
  preview,
  isSplit,
  isPreviewing,
}: {
  write: ReactNode
  preview: ReactNode
  // The side-by-side layout, which a narrow screen shows as tabs.
  isSplit: boolean
  // The Preview tab is open.
  isPreviewing: boolean
}) {
  const { t } = useAppTranslation('components/forum/composer/EditorHalves.tsx')
  // The text's share of the width, in percent.
  const [width, setWidth] = useState(loadWriteWidth)
  const root = useRef<HTMLDivElement>(null)

  const isRtl = () =>
    root.current !== null && getComputedStyle(root.current).direction === 'rtl'

  const resize = (next: number) => {
    const clamped = clampWriteWidth(next)
    setWidth(clamped)
    return clamped
  }
  const drag = useDragResize({
    size: width,
    resize,
    save: saveWriteWidth,
    sizeAt: (event) => {
      if (!root.current) {
        return width
      }
      const box = root.current.getBoundingClientRect()
      const fromStart = isRtl()
        ? box.right - event.clientX
        : event.clientX - box.left
      return (fromStart / box.width) * 100
    },
    keyStep: (key) => {
      if (key !== 'ArrowLeft' && key !== 'ArrowRight') {
        return 0
      }
      const widens = (key === 'ArrowRight') !== isRtl()
      return widens ? KEYBOARD_STEP : -KEYBOARD_STEP
    },
  })

  return (
    <div
      ref={root}
      className={`${styles.halves} ${isSplit ? styles.split : ''} ${
        isPreviewing ? styles.previewing : ''
      }`}
      style={{ '--write-width': `${width}%` } as CSSProperties}
    >
      <div className={styles.write}>{write}</div>
      <div
        className={styles.divider}
        role="separator"
        aria-orientation="vertical"
        aria-label={t('resize')}
        aria-valuenow={Math.round(width)}
        tabIndex={0}
        {...drag}
        onDoubleClick={() => saveWriteWidth(resize(DEFAULT_WRITE_WIDTH))}
      />
      <div className={styles.preview}>{preview}</div>
    </div>
  )
}
