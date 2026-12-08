import { usePage } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumCategoryRef,
  ForumPost,
  ForumThread,
  ForumTrack,
  ForumTrackOption,
  Paginated,
} from '@/components/forum/types'
import { placeholderIconUrl } from '@/utils/forum/placeholders'
import { categoryToneClass } from '../categories/category-tone'

// Somewhere to search in, offered when the search box is clicked.
export type SearchScope = { key: string; label: string } & (
  | {
      // The posts of the thread being read, which are searched in the browser.
      kind: 'thread'
      posts: ForumPost[]
    }
  | {
      // The filter is added to the search, such as "#programming".
      kind: 'category'
      filter: string
      toneClass: string
    }
  | { kind: 'track'; filter: string; iconUrl: string }
  // The whole forum.
  | { kind: 'all' }
)

type ScopeProps = {
  // A thread page.
  thread?: ForumThread
  posts?: Paginated<ForumPost>
  // A thread list.
  category?: ForumCategory | null
  categories?: ForumCategory[]
  tracks?: ForumTrackOption[]
  track?: string | null
}

// Where the reader is: the thread, its category and its track, or the category
// and track of a list. Then the whole forum.
export function useSearchScopes(): SearchScope[] {
  const { component, props } = usePage<ScopeProps>()

  if (component === 'Forum/Threads/Show' && props.thread && props.posts) {
    const { thread, posts } = props
    return [
      {
        kind: 'thread',
        key: `thread-${thread.id}`,
        label: thread.title,
        posts: posts.results,
      },
      categoryScope(thread.category),
      ...(thread.track
        ? [
            trackScope(
              thread.track,
              placeholderIconUrl('tracks', thread.track.slug)
            ),
          ]
        : []),
      allScope(`thread-${thread.id}`),
    ]
  }

  if (component === 'Forum/Threads/Index' && props.category) {
    const { category, categories = [], tracks = [] } = props
    const parent = categories.find((c) => c.id === category.parentId)
    const track = tracks.find((t) => t.slug === props.track)
    return [
      categoryScope({ ...category, parent }),
      ...(track ? [trackScope(track, track.iconUrl)] : []),
      allScope(`category-${category.id}`),
    ]
  }

  return []
}

// Its key has the page in it, so choosing it is forgotten on the next page.
function allScope(page: string): SearchScope {
  return { kind: 'all', key: `all-${page}`, label: 'All threads' }
}

function categoryScope(category: ForumCategoryRef): SearchScope {
  return {
    kind: 'category',
    key: `category-${category.id}`,
    label: category.name,
    filter: `#${category.path.replace('/', ':')}`,
    toneClass: categoryToneClass(category),
  }
}

function trackScope(track: ForumTrack, iconUrl: string): SearchScope {
  return {
    kind: 'track',
    key: `track-${track.slug}`,
    label: track.title,
    filter: `track:${track.slug}`,
    iconUrl,
  }
}
