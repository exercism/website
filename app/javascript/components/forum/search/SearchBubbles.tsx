import React, { useEffect, useRef } from 'react'
import { CloseIcon } from '../icons'
import styles from './SearchBubbles.module.css'

const THIS_CATEGORY = 'This category'

// The filters of a search, such as "@iHiD", as bubbles before its text.
export function SearchBubbles({
  filters,
  thisCategory,
  onRemove,
}: {
  filters: string[]
  // The filter of the category being read, which says "This category".
  thisCategory?: string
  onRemove: (filter: string) => void
}) {
  const list = useRef<HTMLUListElement>(null)

  // The newest is at the end.
  useEffect(() => {
    if (list.current) {
      list.current.scrollLeft = list.current.scrollWidth
    }
  }, [filters.length])

  if (filters.length === 0) {
    return null
  }
  return (
    <ul className={styles.bubbles} aria-label="Filters" ref={list}>
      {filters.map((filter) => {
        const label = filter === thisCategory ? THIS_CATEGORY : filter
        return (
          <li key={filter} className={styles.bubble}>
            <span>{label}</span>
            <button
              type="button"
              aria-label={`Remove ${label}`}
              onClick={() => onRemove(filter)}
            >
              <CloseIcon />
            </button>
          </li>
        )
      })}
    </ul>
  )
}
