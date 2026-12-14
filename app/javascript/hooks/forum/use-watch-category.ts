import { router } from '@inertiajs/react'
import type { ThreadsIndexProps, WatchedList } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { unwatchCategory, watchCategory } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// Watches the list, or stops, and updates the page's
// categoryViewerState. If the browser has moved to another list by
// the time the API answers, the page stays as it is.
// onSaved gets whether they now watch it.
export function useWatchCategory(
  list: WatchedList,
  isWatching: boolean,
  onSaved: (isWatching: boolean) => void
) {
  const { t } = useAppTranslation('hooks/forum/use-watch-category.ts')
  const { busy, run } = useForumWrite()

  const toggle = () =>
    run(async () => {
      const watching = isWatching
        ? await unwatchCategory(list)
        : await watchCategory(list)
      router.replace({
        preserveScroll: true,
        preserveState: true,
        props: (current: Record<string, unknown>) =>
          withCategoryWatchChanged(current, list, watching),
      })
      onSaved(watching)
    }, t('saveFailed'))

  return { busy, toggle }
}

export function withCategoryWatchChanged(
  props: Record<string, unknown>,
  list: WatchedList,
  isWatching: boolean
): Record<string, unknown> {
  const { category, track, exercise, locale, categoryViewerState } =
    props as unknown as ThreadsIndexProps
  const isSameList =
    category?.id === list.categoryId &&
    track === list.track &&
    (exercise?.slug ?? null) === list.exercise &&
    locale === list.locale
  if (!isSameList || !categoryViewerState) {
    return props
  }
  return {
    ...props,
    categoryViewerState: { ...categoryViewerState, isWatching },
  }
}
