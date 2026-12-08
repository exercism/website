import { useEffect, useState } from 'react'
import type { QuickSearchResult } from '@/components/forum/types'
import { fetchQuickSearch } from '@/utils/forum/api'

const DEBOUNCE_MS = 250

export type Suggestion = QuickSearchResult['suggestions'][number]

/**
 * The values offered for a filter being typed, such as the handles for "@ih",
 * and which of them the arrow keys have picked (-1 for none). They load after
 * a pause in the typing, and a new list picks none.
 */
export function useFilterSuggestions(startedFilter: string | undefined) {
  const [suggestions, setSuggestions] = useState<Suggestion[]>([])
  const [active, setActive] = useState(-1)

  useEffect(() => {
    if (!startedFilter) {
      setSuggestions([])
      return
    }
    // A reply that arrives after more typing is ignored.
    let live = true
    const show = (found: Suggestion[]) => {
      if (live) {
        setSuggestions(found)
        setActive(-1)
      }
    }
    const timer = setTimeout(() => {
      fetchQuickSearch(startedFilter)
        .then((result) => show(result.suggestions))
        .catch(() => show([]))
    }, DEBOUNCE_MS)
    return () => {
      live = false
      clearTimeout(timer)
    }
  }, [startedFilter])

  return { suggestions, active, setActive }
}
