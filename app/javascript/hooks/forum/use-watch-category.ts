import { router } from '@inertiajs/react'
import type { ThreadsIndexProps } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { unwatchCategory, watchCategory } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// Watches the category, or stops, and updates the list's
// categoryViewerState. If the browser has moved to another category's list by
// the time the API answers, the page stays as it is.
export function useWatchCategory(categoryId: string, isWatching: boolean) {
  const { t } = useAppTranslation('hooks/forum/use-watch-category.ts')
  const { busy, run } = useForumWrite()

  const toggle = () =>
    run(async () => {
      const watching = isWatching
        ? await unwatchCategory(categoryId)
        : await watchCategory(categoryId)
      router.replace({
        preserveScroll: true,
        preserveState: true,
        props: (current: Record<string, unknown>) =>
          withCategoryWatchChanged(current, categoryId, watching),
      })
    }, t('saveFailed'))

  return { busy, toggle }
}

export function withCategoryWatchChanged(
  props: Record<string, unknown>,
  categoryId: string,
  isWatching: boolean
): Record<string, unknown> {
  const { category, categoryViewerState } = props as Partial<ThreadsIndexProps>
  if (category?.id !== categoryId || !categoryViewerState) {
    return props
  }
  return {
    ...props,
    categoryViewerState: { ...categoryViewerState, isWatching },
  }
}
