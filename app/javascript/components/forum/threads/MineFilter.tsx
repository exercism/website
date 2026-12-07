import React, { useEffect, useId, useRef, useState } from 'react'
import { router } from '@inertiajs/react'
import type { MineFilter as Mine } from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { PLACEHOLDER_MINE_COUNTS } from '@/utils/forum/placeholders'
import { CheckIcon, ChevronDownIcon } from '../icons'
import styles from './MineFilter.module.css'

const CHOICES: { id: Mine; label: string }[] = [
  { id: 'started', label: 'Started by me' },
  { id: 'involved', label: "I'm involved in" },
  { id: 'watching', label: "I'm watching" },
]

interface MineFilterProps {
  selected: Mine[]
  // The list's URL when the choice is changed, with the other filters kept.
  hrefFor: (selected: Mine[]) => string
  // For a signed-out visitor, who has no list to visit. It is called in place
  // of the visit, and the choices have no counts.
  onChoose?: (selected: Mine[]) => void
}

// The "Your threads" dropdown, which narrows the list to the user's own
// threads. With more than one choice on, the list shows the threads that match
// any of them. The menu stays open while choices are changed.
export function MineFilter({ selected, hrefFor, onChoose }: MineFilterProps) {
  const [open, setOpen] = useState(false)
  const root = useRef<HTMLDivElement>(null)
  const button = useRef<HTMLButtonElement>(null)
  const menuId = useId()

  useEffect(() => {
    if (!open) {
      return
    }
    const closeOutside = (event: MouseEvent) => {
      if (!root.current?.contains(event.target as Node)) {
        setOpen(false)
      }
    }
    const closeOnEscape = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        setOpen(false)
        button.current?.focus()
      }
    }
    document.addEventListener('mousedown', closeOutside)
    document.addEventListener('keydown', closeOnEscape)
    return () => {
      document.removeEventListener('mousedown', closeOutside)
      document.removeEventListener('keydown', closeOnEscape)
    }
  }, [open])

  const visit = (next: Mine[]) =>
    router.get(
      hrefFor(next),
      {},
      { only: THREAD_LIST_PROPS, preserveState: true, preserveScroll: true }
    )

  const choose = onChoose ?? visit

  const toggle = (id: Mine) =>
    choose(
      CHOICES.map((choice) => choice.id).filter(
        (choice) => selected.includes(choice) !== (choice === id)
      )
    )

  return (
    <div ref={root} className={styles.filter}>
      <button
        ref={button}
        type="button"
        aria-expanded={open}
        aria-controls={menuId}
        className={`${styles.button} ${selected.length > 0 ? styles.on : ''}`}
        onClick={() => setOpen(!open)}
      >
        Your threads
        {selected.length > 0 && (
          <span className={styles.count}>{selected.length}</span>
        )}
        <ChevronDownIcon className={styles.chevron} />
      </button>
      {open && (
        <div
          id={menuId}
          role="group"
          aria-label="Your threads"
          className={styles.menu}
        >
          {CHOICES.map(({ id, label }) => (
            <label key={id} className={styles.choice}>
              <input
                type="checkbox"
                checked={selected.includes(id)}
                onChange={() => toggle(id)}
              />
              <span className={styles.box} aria-hidden="true">
                <CheckIcon />
              </span>
              {label}
              {!onChoose && (
                <small aria-hidden="true">{PLACEHOLDER_MINE_COUNTS[id]}</small>
              )}
            </label>
          ))}
          {selected.length > 0 && (
            <button
              type="button"
              className={styles.clear}
              onClick={() => choose([])}
            >
              Clear
            </button>
          )}
        </div>
      )}
    </div>
  )
}
