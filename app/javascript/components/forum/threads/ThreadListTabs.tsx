import React from 'react'
import { Link } from '@inertiajs/react'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import styles from './ThreadListTabs.module.css'

export type ThreadListTab = 'latest' | 'top' | 'unread' | 'new'

interface ThreadListTabsProps {
  basePath: string
  active: ThreadListTab
  // Unread and New need a user, so they only appear on the forum's front page.
  includePersonal?: boolean
}

const LABELS: Record<ThreadListTab, string> = {
  latest: 'Latest',
  top: 'Top',
  unread: 'Unread',
  new: 'New',
}

export function ThreadListTabs({
  basePath,
  active,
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
          href={hrefFor(basePath, tab)}
          only={THREAD_LIST_PROPS}
          className={`${styles.tab} ${tab === active ? styles.active : ''}`}
          aria-current={tab === active ? 'page' : undefined}
        >
          {LABELS[tab]}
        </Link>
      ))}
    </nav>
  )
}

function hrefFor(basePath: string, tab: ThreadListTab): string {
  switch (tab) {
    case 'latest':
      return basePath
    case 'top':
      return `${basePath}?order=top`
    case 'unread':
    case 'new':
      return `${basePath}?filter=${tab}`
  }
}
