import React from 'react'
import type {
  CategoryViewerState,
  ForumCategory,
} from '@/components/forum/types'
import { useWatchCategory } from '@/hooks/forum/use-watch-category'
import { useAppTranslation } from '@/i18n/useAppTranslation'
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
  const { t } = useAppTranslation(
    'components/forum/threads/CategoryWatchToggle.tsx'
  )
  const isWatching = viewerState?.isWatching ?? false
  const { busy, toggle } = useWatchCategory(category.id, isWatching)

  if (parent && viewerState?.isWatchingParent) {
    return (
      <WatchButton
        label={t('area.label')}
        watching={t('area.watching')}
        tip={t('area.tipWatchingParent', { category: parent.name })}
        isWatching
        busy={false}
        locked
        onToggle={toggle}
      />
    )
  }

  return (
    <WatchButton
      label={parent ? t('area.label') : t('category.label')}
      watching={parent ? t('area.watching') : t('category.watching')}
      tip={
        parent
          ? isWatching
            ? t('area.tipWatching')
            : t('area.tipNotWatching')
          : isWatching
          ? t('category.tipWatching')
          : t('category.tipNotWatching')
      }
      isWatching={isWatching}
      busy={busy}
      onToggle={toggle}
    />
  )
}
