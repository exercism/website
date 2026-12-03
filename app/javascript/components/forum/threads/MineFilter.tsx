import React from 'react'
import { router } from '@inertiajs/react'
import type { MineFilter as Mine } from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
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
}

// Toggles that narrow the list to the user's own threads. With more than one
// on, the list shows the threads that match any of them.
export function MineFilter({ selected, hrefFor }: MineFilterProps) {
  const toggle = (id: Mine) => {
    const next = selected.includes(id)
      ? selected.filter((choice) => choice !== id)
      : CHOICES.map((choice) => choice.id).filter(
          (choice) => choice === id || selected.includes(choice)
        )
    router.get(
      hrefFor(next),
      {},
      { only: THREAD_LIST_PROPS, preserveState: true, preserveScroll: true }
    )
  }

  return (
    <div role="group" aria-label="Your threads" className={styles.group}>
      <span className={styles.label}>Only show</span>
      {CHOICES.map(({ id, label }) => (
        <button
          key={id}
          type="button"
          aria-pressed={selected.includes(id)}
          className={`${styles.chip} ${selected.includes(id) ? styles.on : ''}`}
          onClick={() => toggle(id)}
        >
          {selected.includes(id) && (
            <svg
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="3"
              aria-hidden="true"
            >
              <path d="M5 12l5 5 9-10" />
            </svg>
          )}
          {label}
        </button>
      ))}
    </div>
  )
}
