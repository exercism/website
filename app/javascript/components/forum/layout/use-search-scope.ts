import { usePage } from '@inertiajs/react'
import type { ForumCategory, ForumThread } from '@/components/forum/types'
import { filterFor } from '@/utils/forum/search-query'

// The category of the thread or the list being read. The search box is kept to
// it until its bubble is removed. The key has the page in it, so removing the
// bubble is forgotten on the next page.
export interface SearchScope {
  key: string
  // Such as "#programming".
  filter: string
}

export function useSearchScope(): SearchScope | null {
  const { component, props } = usePage<{
    thread?: ForumThread
    category?: ForumCategory | null
  }>()

  if (component === 'Forum/Threads/Show' && props.thread) {
    const { id, category } = props.thread
    return { key: `thread-${id}`, filter: categoryFilter(category.path) }
  }
  if (component === 'Forum/Threads/Index' && props.category) {
    const { id, path } = props.category
    return { key: `category-${id}`, filter: categoryFilter(path) }
  }
  return null
}

const categoryFilter = (path: string) => filterFor('category', path)
