// i18n-namespace: components/editor/EditorSheet.tsx
import React, {
  useCallback,
  useLayoutEffect,
  useRef,
  useState,
  type ReactNode,
} from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// The heights the sheet rests at: just its status bar, about half the screen,
// or all of it. Like a maps app, it can be dragged or flicked between them.
export type SheetDetent = 'peek' | 'half' | 'full'

const DETENTS: SheetDetent[] = ['peek', 'half', 'full']
const NEXT: Record<SheetDetent, SheetDetent> = {
  peek: 'half',
  half: 'full',
  full: 'peek',
}
// Share of the sheet's full height that shows at the half detent.
const HALF_SHARE = 0.55
// How far a finger has to move before a press on the handle becomes a drag,
// so that taps on the buttons in it still work.
const DRAG_THRESHOLD_PX = 6
// How far ahead a flick carries the sheet when picking where it settles.
const FLICK_PROJECTION_MS = 200
const TEXT_FIELDS =
  'textarea, [contenteditable="true"], input:not([type]), input[type="text"], input[type="search"]'

type Drag = {
  pointerId: number
  startY: number
  startOffset: number
  offset: number
  moved: boolean
  samples: Array<[time: number, y: number]>
}

export const EditorSheet = ({
  detent,
  onDetentChange,
  peek,
  tabs,
  children,
  className = '',
}: {
  detent: SheetDetent
  onDetentChange: (detent: SheetDetent) => void
  // Always visible: what the learner needs while coding (status, Run).
  peek: ReactNode
  // Visible once the sheet is raised, above the panels.
  tabs: ReactNode
  children: ReactNode
  className?: string
}): JSX.Element => {
  const { t } = useAppTranslation('components/editor/EditorSheet.tsx')
  const sheetRef = useRef<HTMLElement>(null)
  const peekRef = useRef<HTMLDivElement>(null)
  const grabberRef = useRef<HTMLButtonElement>(null)
  const drag = useRef<Drag | null>(null)
  const swallowNextClick = useRef(false)
  const [size, setSize] = useState({ sheet: 0, peek: 0 })

  // Measure before the first paint, so the sheet never shows fully raised for
  // a frame, and again whenever the screen changes size (a keyboard opening,
  // a phone turning).
  useLayoutEffect(() => {
    const sheet = sheetRef.current
    const peekBar = peekRef.current
    if (!sheet || !peekBar) return

    const measure = () => {
      setSize({ sheet: sheet.offsetHeight, peek: peekBar.offsetHeight })
      // The code behind the sheet pads its bottom by this much, so its last
      // lines can be scrolled up above the status bar.
      sheet.parentElement?.style.setProperty(
        '--editor-sheet-peek',
        `${peekBar.offsetHeight}px`
      )
    }

    measure()
    const observer = new ResizeObserver(measure)
    observer.observe(sheet)
    observer.observe(peekBar)

    return () => observer.disconnect()
  }, [])

  // How far down the sheet is moved to show only this much of it.
  const offsetFor = useCallback(
    (target: SheetDetent) => {
      const visible =
        target === 'full'
          ? size.sheet
          : target === 'half'
          ? Math.max(size.peek, Math.round(size.sheet * HALF_SHARE))
          : size.peek

      return Math.max(0, size.sheet - visible)
    },
    [size]
  )

  const setOffset = (offset: number) => {
    sheetRef.current?.style.setProperty('--editor-sheet-offset', `${offset}px`)
  }

  const settle = useCallback(
    (target: SheetDetent) => {
      // Set it here as well as through React: if the sheet settles back where
      // it started, React sees no change and wouldn't undo the drag.
      setOffset(offsetFor(target))
      onDetentChange(target)
    },
    [offsetFor, onDetentChange]
  )

  const onPointerDown = (e: React.PointerEvent) => {
    if (e.button !== 0) return

    drag.current = {
      pointerId: e.pointerId,
      startY: e.clientY,
      startOffset: offsetFor(detent),
      offset: offsetFor(detent),
      moved: false,
      samples: [[e.timeStamp, e.clientY]],
    }
  }

  const onPointerMove = (e: React.PointerEvent) => {
    const current = drag.current
    if (!current || current.pointerId !== e.pointerId) return

    const dy = e.clientY - current.startY
    if (!current.moved) {
      if (Math.abs(dy) < DRAG_THRESHOLD_PX) return

      current.moved = true
      e.currentTarget.setPointerCapture(e.pointerId)
      sheetRef.current?.classList.add('--dragging')
    }

    // Past either end the sheet still follows, at a third of the distance,
    // so it's clear there's nowhere further to go.
    const lowest = offsetFor('peek')
    let offset = current.startOffset + dy
    if (offset < 0) offset /= 3
    if (offset > lowest) offset = lowest + (offset - lowest) / 3

    current.offset = offset
    setOffset(offset)

    current.samples.push([e.timeStamp, e.clientY])
    if (current.samples.length > 5) current.samples.shift()
  }

  const onPointerEnd = (e: React.PointerEvent) => {
    const current = drag.current
    if (!current || current.pointerId !== e.pointerId) return

    drag.current = null
    if (!current.moved) return

    sheetRef.current?.classList.remove('--dragging')
    swallowNextClick.current = true

    const [firstTime, firstY] = current.samples[0]
    const [lastTime, lastY] = current.samples[current.samples.length - 1]
    const velocity = (lastY - firstY) / Math.max(1, lastTime - firstTime)
    const projected = current.offset + velocity * FLICK_PROJECTION_MS

    const nearest = DETENTS.reduce((best, candidate) =>
      Math.abs(offsetFor(candidate) - projected) <
      Math.abs(offsetFor(best) - projected)
        ? candidate
        : best
    )
    settle(nearest)
  }

  // A drag that started on a button shouldn't also press it.
  const onClickCapture = (e: React.MouseEvent) => {
    if (!swallowNextClick.current) return

    swallowNextClick.current = false
    e.preventDefault()
    e.stopPropagation()
  }

  const onKeyDown = (e: React.KeyboardEvent) => {
    if (e.key !== 'Escape' || detent === 'peek') return

    e.stopPropagation()
    settle('peek')
    grabberRef.current?.focus()
  }

  // Typing in a panel (the assistant's chat) needs the room the keyboard
  // leaves, just as typing code lowers the sheet out of the way.
  const raiseForTyping = (e: React.FocusEvent) => {
    if (detent === 'full') return
    if (!(e.target as HTMLElement).matches(TEXT_FIELDS)) return

    settle('full')
  }

  const grabberLabel = {
    peek: t('editorSheet.showPanels'),
    half: t('editorSheet.expandPanels'),
    full: t('editorSheet.collapsePanels'),
  }[detent]
  const lowered = detent === 'peek'

  return (
    <>
      <div
        className={`c-editor-sheet-scrim ${detent === 'full' ? '--on' : ''}`}
        data-testid="editor-sheet-scrim"
        onClick={() => settle('half')}
        aria-hidden="true"
      />
      <section
        ref={sheetRef}
        className={`c-editor-sheet ${className}`}
        data-detent={detent}
        aria-label={t('editorSheet.panels')}
        style={
          {
            '--editor-sheet-offset': `${offsetFor(detent)}px`,
            // The part of the sheet below the screen's edge. The panels stop
            // short of it, so their ends (a chat's input, the last results)
            // stay in view. Lowered, the panels keep their half-height size,
            // rather than collapsing while the sheet slides away.
            '--editor-sheet-hidden': `${offsetFor(
              lowered ? 'half' : detent
            )}px`,
          } as React.CSSProperties
        }
        onKeyDown={onKeyDown}
      >
        <div
          className="--handle"
          onPointerDown={onPointerDown}
          onPointerMove={onPointerMove}
          onPointerUp={onPointerEnd}
          onPointerCancel={onPointerEnd}
          onClickCapture={onClickCapture}
        >
          <div className="--peek" ref={peekRef}>
            <button
              ref={grabberRef}
              type="button"
              className="--grabber"
              aria-label={grabberLabel}
              aria-expanded={!lowered}
              onClick={() => settle(NEXT[detent])}
            />
            <div className="--peek-row">{peek}</div>
          </div>
          <div className="--tabs" inert={lowered}>
            {tabs}
          </div>
        </div>
        <div
          className="--body"
          inert={lowered}
          data-testid="editor-sheet-body"
          onFocus={raiseForTyping}
        >
          {children}
        </div>
      </section>
    </>
  )
}
