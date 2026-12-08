import React from 'react'
import { Link } from '@inertiajs/react'
import type {
  PersonalThreadFilter,
  ThreadOrder,
} from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import styles from './ThreadListTabs.module.css'

export type ThreadListTab = ThreadOrder | PersonalThreadFilter

interface ThreadListTabsProps {
  active: ThreadListTab
  // The list's URL when that tab is chosen, with the other filters kept.
  hrefFor: (tab: ThreadListTab) => string
  // How many threads are in Unread and New. Nothing shows for none.
  counts: Record<PersonalThreadFilter, number> | null
  // For a signed-out visitor, whose Unread and New tabs have no list to visit.
  // They are then buttons that call this, without counts.
  onPersonalTab?: (tab: PersonalThreadFilter) => void
}

const TABS: { id: ThreadListTab; label: string }[] = [
  { id: 'latest', label: 'Latest' },
  { id: 'top', label: 'Top' },
  { id: 'unread', label: 'Unread' },
  { id: 'new', label: 'New' },
]

// The list's sort (Latest or Top) and its personal lists (Unread or New).
export function ThreadListTabs({
  active,
  hrefFor,
  counts,
  onPersonalTab,
}: ThreadListTabsProps) {
  return (
    <nav className={styles.tabs} aria-label="Sort threads">
      {TABS.map(({ id, label }) => {
        const isPersonal = id === 'unread' || id === 'new'
        const className = `${styles.tab} ${id === active ? styles.active : ''}`

        if (isPersonal && onPersonalTab) {
          return (
            <button
              key={id}
              type="button"
              className={className}
              aria-pressed={id === active}
              onClick={() => onPersonalTab(id)}
            >
              {label}
            </button>
          )
        }
        return (
          <Link
            key={id}
            href={hrefFor(id)}
            only={THREAD_LIST_PROPS}
            preserveState
            className={className}
            aria-current={id === active ? 'page' : undefined}
          >
            {label}
            {isPersonal && !!counts?.[id] && <small>{counts[id]}</small>}
          </Link>
        )
      })}
    </nav>
  )
}
