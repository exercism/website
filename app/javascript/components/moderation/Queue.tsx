import React, { useEffect, useState } from 'react'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'

// Shows one item of a queue at a time, with buttons and the arrow keys to step
// through it. When a decision removes the current item, the next one moves
// into its place.
export function Queue<T>({
  items,
  itemKey,
  noun,
  emptyText,
  children,
}: {
  items: T[]
  itemKey: (item: T) => string | number
  noun: string
  emptyText: string
  children: (item: T) => React.ReactNode
}): JSX.Element {
  const [index, setIndex] = useState(0)
  const lastIndex = items.length - 1
  const current = Math.min(index, Math.max(lastIndex, 0))

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (
        event.target instanceof HTMLElement &&
        event.target.closest('input, textarea, select')
      )
        return
      if (event.key === 'ArrowLeft') setIndex((i) => Math.max(i - 1, 0))
      if (event.key === 'ArrowRight')
        setIndex((i) => Math.min(i + 1, lastIndex))
    }
    window.addEventListener('keydown', onKeyDown)

    return () => window.removeEventListener('keydown', onKeyDown)
  }, [lastIndex])

  if (items.length === 0)
    return <div className="c-admin-empty">{emptyText}</div>

  const item = items[current]

  return (
    <div className="c-moderation-queue">
      {items.length > 1 ? (
        <nav className="stepper" aria-label={`Step through the ${noun}s`}>
          <button
            type="button"
            className="btn-default btn-s"
            disabled={current === 0}
            onClick={() => setIndex(current - 1)}
            aria-label={`Previous ${noun}`}
          >
            <GraphicalIcon icon="arrow-left" />
          </button>
          <span className="position">
            {current + 1} of {items.length}
          </span>
          <button
            type="button"
            className="btn-default btn-s"
            disabled={current === lastIndex}
            onClick={() => setIndex(current + 1)}
            aria-label={`Next ${noun}`}
          >
            <GraphicalIcon icon="arrow-right" />
          </button>
        </nav>
      ) : null}

      <div key={itemKey(item)}>{children(item)}</div>
    </div>
  )
}
