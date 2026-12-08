import { useEffect, useRef, useState } from 'react'
import { useSearchResults } from './use-search-results'

const DEBOUNCE_MS = 500

/**
 * The results for a search that changes as it is typed. Any change to the
 * query, by typing or with the fields, searches again after a pause, and the
 * first query searches straight away. `run` searches at once, as Enter does.
 */
export function useSearchAsYouType(query: string, version: string | null) {
  const { state, search, showMore, clear } = useSearchResults(version)
  const searched = useRef<string | null>(null)
  // The bar in the box shows through the pause as well as the request.
  const [waiting, setWaiting] = useState(false)

  const run = (q: string) => {
    setWaiting(false)
    searched.current = q
    if (q) {
      search(q)
    } else {
      clear()
    }
  }

  useEffect(() => {
    if (searched.current === null) {
      run(query)
      return
    }
    if (query === searched.current) {
      setWaiting(false)
      return
    }
    setWaiting(true)
    const timer = setTimeout(() => {
      if (query !== searched.current) {
        run(query)
      }
    }, DEBOUNCE_MS)
    return () => clearTimeout(timer)
    // run is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [query])

  return { state, showMore, run, waiting }
}
