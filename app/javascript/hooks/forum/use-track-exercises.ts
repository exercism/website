import { useEffect, useState } from 'react'
import type { ForumExerciseOption } from '@/components/forum/types'
import { fetchTrackExercises } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

// Exercises don't change while the page is open, so each track's list is
// fetched once.
const cache = new Map<string, ForumExerciseOption[]>()

/**
 * The exercises of a track, for the exercise pickers. It is null while they
 * load, and for no track. If they can't be loaded, the list is empty and the
 * picker keeps the exercise it has.
 */
export function useTrackExercises(
  trackSlug: string | null
): ForumExerciseOption[] | null {
  const [exercises, setExercises] = useState<ForumExerciseOption[] | null>(
    trackSlug ? cache.get(trackSlug) ?? null : null
  )

  useEffect(() => {
    if (!trackSlug) {
      setExercises(null)
      return
    }
    const cached = cache.get(trackSlug)
    if (cached) {
      setExercises(cached)
      return
    }
    setExercises(null)
    let current = true
    fetchTrackExercises(trackSlug)
      .then((fetched) => {
        cache.set(trackSlug, fetched)
        if (current) {
          setExercises(fetched)
        }
      })
      .catch((error: unknown) => {
        reportError(error)
        if (current) {
          setExercises([])
        }
      })
    return () => {
      current = false
    }
  }, [trackSlug])

  return exercises
}
