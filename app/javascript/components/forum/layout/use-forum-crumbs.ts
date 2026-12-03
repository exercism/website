import { usePage } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumCategoryRef,
  ForumThread,
  ForumThreadRef,
  ForumTrackOption,
} from '@/components/forum/types'
import { forumPath, threadListPath, threadPath } from '@/utils/forum/urls'
import type { Crumb } from './Breadcrumbs'

// The props the trail reads. Each page has some of them.
interface CrumbProps {
  category?: ForumCategory | null
  categories?: ForumCategory[]
  tracks?: ForumTrackOption[]
  track?: string | null
  thread?: ForumThread | ForumThreadRef
}

/**
 * The trail in the forum bar, from the forum's front page to the page being
 * shown. The last crumb is the current page and has no link.
 *
 * - A list: Forum › category › area › track
 * - A thread: Forum › category › area › track › thread
 * - A reply: Forum › … › thread › Reply
 * - Search and the new-thread page: Forum › Search, Forum › New thread
 */
export function useForumCrumbs(): Crumb[] {
  const { component, props } = usePage<CrumbProps>()
  const forum: Crumb = { label: 'Forum', href: forumPath() }

  switch (component) {
    case 'Forum/Threads/Index':
      return current([forum, ...listCrumbs(props)])
    case 'Forum/Threads/Show':
      return current([
        forum,
        ...threadCrumbs(props.thread as ForumThread),
        { label: props.thread!.title, href: threadPath(props.thread!) },
      ])
    case 'Forum/Posts/New':
      return current([
        forum,
        { label: props.thread!.title, href: threadPath(props.thread!) },
        { label: 'Reply', href: '' },
      ])
    case 'Forum/Threads/New':
      return current([forum, { label: 'New thread', href: '' }])
    case 'Forum/Search/Index':
      return current([forum, { label: 'Search', href: '' }])
    default:
      return current([forum])
  }
}

// The last crumb is the page itself.
function current(crumbs: Crumb[]): Crumb[] {
  return crumbs.map((crumb, idx) =>
    idx === crumbs.length - 1 ? { label: crumb.label } : crumb
  )
}

// The list's category, its parent if it is an area, and its track.
function listCrumbs({
  category,
  categories = [],
  tracks = [],
  track,
}: CrumbProps): Crumb[] {
  if (!category) return []
  const crumbs: Crumb[] = []
  const parent = category.parentId
    ? categories.find((c) => c.id === category.parentId)
    : null
  if (parent) {
    crumbs.push({
      label: parent.name,
      href: threadListPath({ category: parent }),
    })
  }
  crumbs.push({ label: category.name, href: threadListPath({ category }) })
  if (track) {
    const title =
      track === 'general'
        ? 'General'
        : tracks.find((t) => t.slug === track)?.title ?? track
    crumbs.push({ label: title, href: threadListPath({ category, track }) })
  }
  return crumbs
}

// Where a thread belongs: its category, the category's parent, its track.
function threadCrumbs(thread: ForumThread): Crumb[] {
  const { category, track } = thread
  const crumbs: Crumb[] = []
  const parent: ForumCategoryRef | null | undefined = category.parent
  if (parent) {
    crumbs.push({
      label: parent.name,
      href: threadListPath({ category: parent }),
    })
  }
  crumbs.push({ label: category.name, href: threadListPath({ category }) })
  if (track) {
    crumbs.push({
      label: track.title,
      href: threadListPath({ category, track: track.slug }),
    })
  }
  return crumbs
}
