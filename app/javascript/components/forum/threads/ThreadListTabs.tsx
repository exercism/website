import React from 'react'
import { Link } from '@inertiajs/react'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import styles from './ThreadListTabs.module.css'

export type ThreadListTab = 'latest' | 'top' | 'unread' | 'new'

interface ThreadListTabsProps {
  active: ThreadListTab
  // The list's URL when that tab is chosen, with the other filters kept.
  hrefFor: (tab: ThreadListTab) => string
  // Unread and New need a user.
  includePersonal?: boolean
}

const LABELS: Record<ThreadListTab, string> = {
  latest: 'Latest',
  top: 'Top',
  unread: 'Unread',
  new: 'New',
}

// The list's sort (Latest or Top) and its personal lists (Unread or New).
export function ThreadListTabs({
  active,
  hrefFor,
  includePersonal = false,
}: ThreadListTabsProps) {
  const tabs: ThreadListTab[] = includePersonal
    ? ['latest', 'top', 'unread', 'new']
    : ['latest', 'top']
  return (
    <nav className={styles.tabs} aria-label="Sort threads">
      {tabs.map((tab) => (
        <Link
          key={tab}
          href={hrefFor(tab)}
          only={THREAD_LIST_PROPS}
          preserveState
          className={`${styles.tab} ${tab === active ? styles.active : ''}`}
          aria-current={tab === active ? 'page' : undefined}
        >
          {LABELS[tab]}
        </Link>
      ))}
    </nav>
  )
}
