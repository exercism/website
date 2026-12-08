import { useState } from 'react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
import type { ThreadsIndexProps } from '@/components/forum/types'
import { unwatchCategory, watchCategory } from '@/utils/forum/api'
import { ForumRequestError, refusalMessage } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'

// Watches the category, or stops, and updates the list's
// categoryViewerState. If the browser has moved to another category's list by
// the time the API answers, the page stays as it is.
export function useWatchCategory(categoryId: string, isWatching: boolean) {
  const [busy, setBusy] = useState(false)

  const toggle = async () => {
    if (busy) {
      return
    }
    setBusy(true)
    try {
      const watching = isWatching
        ? await unwatchCategory(categoryId)
        : await watchCategory(categoryId)
      router.replace({
        preserveScroll: true,
        preserveState: true,
        props: (current: Record<string, unknown>) =>
          withCategoryWatchChanged(current, categoryId, watching),
      })
    } catch (error) {
      if (!(error instanceof ForumRequestError)) {
        reportError(error)
      }
      toast.error(
        refusalMessage(error, "We couldn't change that. Please try again.")
      )
    } finally {
      setBusy(false)
    }
  }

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
