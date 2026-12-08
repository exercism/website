import { useRef, useState } from 'react'
import type {
  ForumSearchResult,
  SearchIndexProps,
} from '@/components/forum/types'
import { searchPath, withPage } from '@/utils/forum/urls'

// The search page's props, asked for as an Inertia partial reload does, so that
// the modal can show them over any page.
export async function fetchSearchProps<K extends keyof SearchIndexProps>(
  path: string,
  only: K[],
  version: string | null
): Promise<Pick<SearchIndexProps, K>> {
  const response = await fetch(path, {
    headers: {
      Accept: 'application/json',
      'X-Requested-With': 'XMLHttpRequest',
      'X-Inertia': 'true',
      'X-Inertia-Version': version ?? '',
      'X-Inertia-Partial-Component': 'Forum/Search/Index',
      'X-Inertia-Partial-Data': only.join(','),
    },
  })
  if (!response.ok) {
    throw new Error(`The search failed to load: ${response.status}`)
  }
  return (await response.json()).props
}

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
        setState((current) => ({
          q,
          results: [
            ...(page > 1 && current ? current.results : []),
            ...(results?.results ?? []),
          ],
          totalCount: results?.meta.totalCount ?? 0,
          page,
          totalPages: results?.meta.totalPages ?? 1,
          loading: false,
          failed: false,
        }))
      })
      .catch(() => {
        if (request === latest.current) {
          setState(
            (current) => current && { ...current, loading: false, failed: true }
          )
        }
      })
  }

  return {
    state,
    search: (q: string) => load(q, 1),
    showMore: () => state && load(state.q, state.page + 1),
    clear: () => {
      latest.current += 1
      setState(null)
    },
  }
}
