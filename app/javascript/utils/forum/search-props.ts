import type { SearchIndexProps } from '@/components/forum/types'

// After a deploy, the server answers a page built before it with a 409, because
// the page's Inertia version is out of date. Only a full page load gets past it.
export class OutdatedPageError extends Error {}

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
  if (response.status === 409) {
    throw new OutdatedPageError('The page is older than the server')
  }
  if (!response.ok) {
    throw new Error(`The search failed to load: ${response.status}`)
  }
  return (await response.json()).props
}
