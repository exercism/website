import React, { useEffect, useId, useRef, useState } from 'react'
import { router } from '@inertiajs/react'
import type { MineFilter as Mine, ThreadStatus } from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import {
  PLACEHOLDER_MINE_COUNTS,
  PLACEHOLDER_STATUS_COUNTS,
} from '@/utils/forum/placeholders'
import { CheckIcon, FunnelIcon } from '../icons'
import { ActionTip } from '../common/ActionTip'
import styles from './MineFilter.module.css'

const CHOICES: { id: Mine; label: string }[] = [
  { id: 'started', label: 'Started by me' },
  { id: 'involved', label: "I'm involved in" },
  { id: 'watching', label: "I'm watching" },
]

const STATUSES: { id: ThreadStatus; label: string }[] = [
  { id: 'unsolved', label: 'Unsolved' },
  { id: 'solved', label: 'Solved' },
]

interface MineFilterProps {
  selected: Mine[]
  status: ThreadStatus | null
  // The list's URL when a choice is changed, with the other filters kept.
  hrefFor: (selected: Mine[], status: ThreadStatus | null) => string
  // For a signed-out visitor, who has no threads of their own to list. It is
  // called in place of the visit when those choices change. Solved and Unsolved
  // work for everyone. The choices have no counts.
  onChoose?: (selected: Mine[]) => void
}

// The "Filter" dropdown, which narrows the list to the user's own threads, and
// to solved or unsolved ones. With more than one of the user's own on, the list
// shows the threads that match any of them. Solved and Unsolved replace each
// other. The menu stays open while choices are changed.
export function MineFilter({
  selected,
  status,
  hrefFor,
  onChoose,
}: MineFilterProps) {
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

  // The props change only when a visit returns, and a second visit cancels the
  // first, so each choice starts from the last one asked for.
  const requested = useRef({ mine: selected, status })
  useEffect(() => {
    requested.current = { mine: selected, status }
  }, [selected, status])

  const visit = (nextMine: Mine[], nextStatus: ThreadStatus | null) => {
    requested.current = { mine: nextMine, status: nextStatus }
    router.get(
      hrefFor(nextMine, nextStatus),
      {},
      { only: THREAD_LIST_PROPS, preserveState: true, preserveScroll: true }
    )
  }

  const choose = (next: Mine[]) => {
    if (onChoose) {
      requested.current = { ...requested.current, mine: next }
      onChoose(next)
    } else {
      visit(next, requested.current.status)
    }
  }
  const total = selected.length + (status ? 1 : 0)

  const toggle = (id: Mine) => {
    const { mine } = requested.current
    choose(
      CHOICES.map((choice) => choice.id).filter(
        (choice) => mine.includes(choice) !== (choice === id)
      )
    )
  }

  const toggleStatus = (id: ThreadStatus) => {
    const current = requested.current
    visit(current.mine, current.status === id ? null : id)
  }

  return (
    <div ref={root} className={styles.filter}>
      <ActionTip label="Filter" disabled={open}>
        <button
          ref={button}
          type="button"
          aria-label={total > 0 ? `Filter, ${total} on` : 'Filter'}
          aria-expanded={open}
          aria-controls={menuId}
          className={`${styles.button} ${total > 0 ? styles.on : ''}`}
          onClick={() => setOpen(!open)}
        >
          <FunnelIcon />
          {total > 0 && <span className={styles.count}>{total}</span>}
        </button>
      </ActionTip>
      {open && (
        <div
          id={menuId}
          role="group"
          aria-label="Filter"
          className={styles.menu}
        >
          {CHOICES.map(({ id, label }) => (
            <Choice
              key={id}
              label={label}
              checked={selected.includes(id)}
              count={onChoose ? undefined : PLACEHOLDER_MINE_COUNTS[id]}
              onChange={() => toggle(id)}
            />
          ))}
          <hr className={styles.divider} />
          {STATUSES.map(({ id, label }) => (
            <Choice
              key={id}
              label={label}
              checked={status === id}
              count={onChoose ? undefined : PLACEHOLDER_STATUS_COUNTS[id]}
              onChange={() => toggleStatus(id)}
            />
          ))}
          {total > 0 && (
            <button
              type="button"
              className={`btn-default btn-xs ${styles.clear}`}
              onClick={() => (status ? visit([], null) : choose([]))}
            >
              Clear
            </button>
          )}
        </div>
      )}
    </div>
  )
}

function Choice({
  label,
  checked,
  count,
  onChange,
}: {
  label: string
  checked: boolean
  count?: number
  onChange: () => void
}) {
  return (
    <label className={styles.choice}>
      <input type="checkbox" checked={checked} onChange={onChange} />
      <span className={styles.box} aria-hidden="true">
        <CheckIcon />
      </span>
      {label}
      {count !== undefined && <small aria-hidden="true">{count}</small>}
    </label>
  )
}
