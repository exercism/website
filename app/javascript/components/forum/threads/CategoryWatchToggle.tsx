import React from 'react'
import type {
  CategoryViewerState,
  ForumCategory,
} from '@/components/forum/types'
import { useWatchCategory } from '@/hooks/forum/use-watch-category'
import { WatchButton } from '../common/WatchButton'

// The eye button that watches the listed category. Watching a
// category covers all its areas, so an area of a watched category has the button
// on and locked.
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

  const kind = parent ? 'area' : 'category'

  if (parent && viewerState?.isWatchingParent) {
    return (
      <WatchButton
        label={`Watch this ${kind}`}
        watching={`Watching ${kind}`}
        tip={`You're watching every area of ${parent.name}`}
        isWatching
        busy={false}
        locked
        onToggle={toggle}
      />
    )
  }

  return (
    <WatchButton
      label={`Watch this ${kind}`}
      watching={`Watching ${kind}`}
      tip={
        isWatching
          ? `You are watching this ${kind}. Click to unwatch.`
          : `You aren't watching this ${kind}. Click to watch.`
      }
      isWatching={isWatching}
      busy={busy}
      onToggle={toggle}
    />
  )
}
