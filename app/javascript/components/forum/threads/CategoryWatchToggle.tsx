import React from 'react'
import toast from 'react-hot-toast'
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
  name,
  category,
  track,
  exercise,
  locale,
  viewerState,
}: {
  // The page's heading, such as "Building Exercism › Rust".
  name: string
  category: ForumCategory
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
    isWatching,
    (watching) =>
      toast.success(
        watching ? t('watching', { name }) : t('noLongerWatching', { name })
      )
  )
  const within = viewerState?.watchingWithin ?? null

  return (
    <WatchButton
      label={t('watch', { name })}
      tip={
        within
          ? t('tipWatchingWithin', { name: within })
          : isWatching
          ? t('unwatch', { name })
          : t('watch', { name })
      }
      isWatching={isWatching || within !== null}
      busy={busy}
      locked={within !== null}
      onToggle={toggle}
    />
  )
}
