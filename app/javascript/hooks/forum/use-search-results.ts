import { useRef, useState } from 'react'
import type { ForumSearchResult } from '@/components/forum/types'
import { OutdatedPageError, fetchSearchProps } from '@/utils/forum/search-props'
import { searchPath, withPage } from '@/utils/forum/urls'

export interface SearchState {
  // What was searched for.
  q: string
  results: ForumSearchResult[]
  totalCount: number
  page: number
  totalPages: number
  loading: boolean
  // The last request failed.
  failed: boolean
}

// The results of a search, a page at a time. The last results stay until the next
// ones arrive.
export function useSearchResults(version: string | null) {
  const [state, setState] = useState<SearchState | null>(null)
  // Only the latest request may change the results.
  const latest = useRef(0)

  const load = (q: string, page: number) => {
    const request = ++latest.current
    const path = withPage(searchPath({ q }), page)
    setState((current) => ({
      ...(current ?? {
        q,
        results: [],
        totalCount: 0,
        page: 1,
        totalPages: 1,
      }),
      loading: true,
      failed: false,
    }))
    fetchSearchProps(path, ['results'], version)
      .then(({ results }) => {
        if (request !== latest.current) {
          return
        }
        setState({
          q,
          results: results?.results ?? [],
          totalCount: results?.meta.totalCount ?? 0,
          page,
          totalPages: results?.meta.totalPages ?? 1,
          loading: false,
          failed: false,
        })
      })
      .catch((error) => {
        if (request !== latest.current) {
          return
        }
        // Trying again would fail the same way, so the search page loads in
        // full with the search.
        if (error instanceof OutdatedPageError) {
          window.location.assign(searchPath({ q }))
          return
        }
        setState(
          (current) => current && { ...current, loading: false, failed: true }
        )
      })
  }

  return {
    state,
    search: (q: string) => load(q, 1),
    goToPage: (page: number) => {
      // The request could be for another search, which this would replace.
      if (state && !state.loading) {
        load(state.q, page)
      }
    },
    clear: () => {
      latest.current += 1
      setState(null)
    },
  }
}
