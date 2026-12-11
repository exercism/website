import React, { useEffect, useId, useRef, useState } from 'react'
import type { MineFilter as Mine, ThreadStatus } from '@/components/forum/types'
import { fetchFilterCounts, type FilterCounts } from '@/utils/forum/api'
import { visitThreadList } from '@/utils/forum/partial-reloads'
import { reportError } from '@/utils/forum/report-error'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { FunnelIcon } from '../icons'
import { ActionTip } from '../common/ActionTip'
import { FilterMenuChoice } from './FilterMenuChoice'
import styles from './ThreadFilterMenu.module.css'

const CHOICES: Mine[] = ['started', 'involved', 'watching']

const STATUSES: ThreadStatus[] = ['unresolved', 'resolved']

interface ThreadFilterMenuProps {
  selected: Mine[]
  status: ThreadStatus | null
  // The list's URL when a choice is changed, with the other filters kept.
  hrefFor: (selected: Mine[], status: ThreadStatus | null) => string
  // For a signed-out visitor, who has no threads of their own to list. It is
  // called in place of the visit when those choices change. Resolved and Unresolved
  // work for everyone. The choices have no counts.
  // For a signed-in user, each choice shows how many threads it would list. The
  // menu fetches the counts when it opens, so the list's own load doesn't pay for
  // them.
  onChoose?: (selected: Mine[]) => void
}

// The "Filter" dropdown, which narrows the list to the user's own threads, and
// to resolved or unresolved ones. With more than one of the user's own on, the list
// shows the threads that match any of them. Resolved and Unresolved replace each
// other. The menu stays open while choices are changed.
export function ThreadFilterMenu({
  selected,
  status,
  hrefFor,
  onChoose,
}: ThreadFilterMenuProps) {
  const { t } = useAppTranslation(
    'components/forum/threads/ThreadFilterMenu.tsx'
  )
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

  const counts = useFilterCounts(
    open && !onChoose ? hrefFor(selected, status) : null
  )

  const visit = (nextMine: Mine[], nextStatus: ThreadStatus | null) => {
    requested.current = { mine: nextMine, status: nextStatus }
    visitThreadList(hrefFor(nextMine, nextStatus))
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
      CHOICES.filter((choice) => mine.includes(choice) !== (choice === id))
    )
  }

  const toggleStatus = (id: ThreadStatus) => {
    const current = requested.current
    visit(current.mine, current.status === id ? null : id)
  }

  return (
    <div ref={root} className={styles.filter}>
      <ActionTip label={t('filter')} disabled={open}>
        <button
          ref={button}
          type="button"
          aria-label={total > 0 ? t('filterOn', { count: total }) : t('filter')}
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
          aria-label={t('filter')}
          className={styles.menu}
        >
          {CHOICES.map((id) => (
            <FilterMenuChoice
              key={id}
              label={
                id === 'started'
                  ? t('startedByMe')
                  : id === 'involved'
                  ? t('involved')
                  : t('watching')
              }
              checked={selected.includes(id)}
              count={counts?.mine[id]}
              onChange={() => toggle(id)}
            />
          ))}
          <hr className={styles.divider} />
          {STATUSES.map((id) => (
            <FilterMenuChoice
              key={id}
              label={id === 'resolved' ? t('resolved') : t('unresolved')}
              checked={status === id}
              count={counts?.status[id]}
              onChange={() => toggleStatus(id)}
            />
          ))}
          {total > 0 && (
            <button
              type="button"
              className={`btn-default btn-xs ${styles.clear}`}
              onClick={() => (status ? visit([], null) : choose([]))}
            >
              {t('clear')}
            </button>
          )}
        </div>
      )}
    </div>
  )
}

// The counts for the list at `list`, or null while they load, after a failure, or
// with no list. Each list's counts are fetched once while the menu is mounted.
function useFilterCounts(list: string | null): FilterCounts | null {
  const cache = useRef(new Map<string, FilterCounts>())
  const [counts, setCounts] = useState<FilterCounts | null>(null)

  useEffect(() => {
    if (list === null) {
      return
    }
    const cached = cache.current.get(list)
    setCounts(cached ?? null)
    if (cached) {
      return
    }
    let current = true
    fetchFilterCounts(list)
      .then((fetched) => {
        cache.current.set(list, fetched)
        if (current) {
          setCounts(fetched)
        }
      })
      .catch(reportError)
    return () => {
      current = false
    }
  }, [list])

  return list === null ? null : counts
}
