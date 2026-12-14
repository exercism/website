import React from 'react'
import type {
  CategoryViewerState,
  ForumCategory,
} from '@/components/forum/types'
import { useWatchCategory } from '@/hooks/forum/use-watch-category'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { WatchButton } from '../common/WatchButton'

// The eye button that watches exactly the list in the page's heading: the
// category, or its threads about a track, an exercise or a language. A watch
// on a wider list covers this one, so the button is then on and locked.
export function CategoryWatchToggle({
  category,
  parent,
  track,
  exercise,
  locale,
  viewerState,
}: {
  category: ForumCategory
  parent: ForumCategory | null
  track: string | null
  exercise: string | null
  locale: string | null
  viewerState: CategoryViewerState | null
}) {
  const { t } = useAppTranslation(
    'components/forum/threads/CategoryWatchToggle.tsx'
  )
  const isWatching = viewerState?.isWatching ?? false
  const { busy, toggle } = useWatchCategory(
    { categoryId: category.id, track, exercise, locale },
    isWatching
  )
  const within = viewerState?.watchingWithin ?? null
  const text =
    track || locale
      ? {
          label: t('list.label'),
          watching: t('list.watching'),
          tipWatching: t('list.tipWatching'),
          tipNotWatching: t('list.tipNotWatching'),
          tipWithin: t('list.tipWatchingWithin', { list: within }),
        }
      : parent
      ? {
          label: t('area.label'),
          watching: t('area.watching'),
          tipWatching: t('area.tipWatching'),
          tipNotWatching: t('area.tipNotWatching'),
          tipWithin: t('area.tipWatchingParent', { category: within }),
        }
      : {
          label: t('category.label'),
          watching: t('category.watching'),
          tipWatching: t('category.tipWatching'),
          tipNotWatching: t('category.tipNotWatching'),
          tipWithin: '',
        }

  return (
    <WatchButton
      label={text.label}
      watching={text.watching}
      tip={
        within
          ? text.tipWithin
          : isWatching
          ? text.tipWatching
          : text.tipNotWatching
      }
      isWatching={isWatching || within !== null}
      busy={busy}
      locked={within !== null}
      onToggle={toggle}
    />
  )
}
