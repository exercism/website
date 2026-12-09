import React from 'react'
import type {
  PersonalThreadFilter,
  ThreadOrder,
} from '@/components/forum/types'
import { ThreadListLink } from './ThreadListLink'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ThreadListTabs.module.css'

type ThreadListTab = ThreadOrder | PersonalThreadFilter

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

const TABS: ThreadListTab[] = ['latest', 'top', 'unread', 'new']

// The list's sort (Latest or Top) and its personal lists (Unread or New).
export function ThreadListTabs({
  active,
  hrefFor,
  counts,
  onPersonalTab,
}: ThreadListTabsProps) {
  const { t } = useAppTranslation('components/forum/threads/ThreadListTabs.tsx')

  return (
    <nav className={styles.tabs} aria-label={t('sortThreads')}>
      {TABS.map((id) => {
        const label =
          id === 'latest'
            ? t('latest')
            : id === 'top'
            ? t('top')
            : id === 'unread'
            ? t('unread')
            : t('new')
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
          <ThreadListLink
            key={id}
            href={hrefFor(id)}
            className={className}
            aria-current={id === active ? 'page' : undefined}
          >
            {label}
            {isPersonal && !!counts?.[id] && <small>{counts[id]}</small>}
          </ThreadListLink>
        )
      })}
    </nav>
  )
}
