import React from 'react'
import type {
  CategoryViewerState,
  ForumCategory,
} from '@/components/forum/types'
import { useWatchCategory } from '@/hooks/forum/use-watch-category'
import { WatchSwitch } from '../common/WatchSwitch'
import styles from './CategoryWatchToggle.module.css'

// The "Watch this category" switch, in the listed category's card. Watching a
// category covers all its areas, so an area of a watched category shows that
// in place of the switch.
export function CategoryWatchToggle({
  category,
  parent,
  viewerState,
}: {
  category: ForumCategory
  parent: ForumCategory | null
  viewerState: CategoryViewerState | null
}) {
  const isWatching = viewerState?.isWatching ?? false
  const { busy, toggle } = useWatchCategory(category.id, isWatching)

  if (parent && viewerState?.isWatchingParent) {
    return (
      <p className={styles.covered}>
        You&apos;re watching every area of {parent.name}.
      </p>
    )
  }

  return (
    <div className={styles.toggle}>
      <WatchSwitch
        label={parent ? 'Watch this area' : 'Watch this category'}
        isWatching={isWatching}
        busy={busy}
        onToggle={toggle}
        className={styles.switch}
      />
    </div>
  )
}
