import type {
  ForumCategoryRef,
  MineFilter,
  PersonalThreadFilter,
  ThreadOrder,
} from '@/components/forum/types'

export function forumPath(): string {
  return '/forum'
}

export function threadPath(
  thread: { slug: string; id: number },
  postNumber?: number
): string {
  const base = `/forum/t/${thread.slug}/${thread.id}`
  return postNumber && postNumber > 1 ? `${base}/${postNumber}` : base
}

export function replyPath(
  thread: { slug: string; id: number },
  replyToPostNumber?: number
): string {
  const base = `/forum/t/${thread.slug}/${thread.id}/reply`
  return replyToPostNumber ? `${base}?to=${replyToPostNumber}` : base
}

// What the composer starts with. The track and exercise are slugs.
export interface NewThreadDefaults {
  categoryId?: number
  trackSlug?: string | null
  exerciseSlug?: string | null
}

export function newThreadPath(defaults: NewThreadDefaults = {}): string {
  const query = new URLSearchParams()
  if (defaults.categoryId) {
    query.set('category', String(defaults.categoryId))
  }
  if (defaults.trackSlug) {
    query.set('track', defaults.trackSlug)
  }
  if (defaults.exerciseSlug) {
    query.set('exercise', defaults.exerciseSlug)
  }
  const qs = query.toString()
  return qs ? `/forum/new?${qs}` : '/forum/new'
}

export function categoryPath(category: Pick<ForumCategoryRef, 'path'>): string {
  return `/forum/c/${category.path}`
}

// What the thread list shows. Everything is in the URL, and a filter that
// isn't set is left out, so each list has one URL.
export interface ThreadListChoices {
  category?: Pick<ForumCategoryRef, 'path'> | null
  // A track's slug, or "general" for threads about no track.
  track?: string | null
  mine?: MineFilter[]
  order?: ThreadOrder
  filter?: PersonalThreadFilter | null
  page?: number
}

export function threadListPath(choices: ThreadListChoices = {}): string {
  const base = choices.category ? categoryPath(choices.category) : forumPath()
  const query = new URLSearchParams()
  if (choices.track) {
    query.set('track', choices.track)
  }
  if (choices.mine && choices.mine.length > 0) {
    query.set('mine', choices.mine.join(','))
  }
  if (choices.filter) {
    query.set('filter', choices.filter)
  } else if (choices.order && choices.order !== 'latest') {
    query.set('order', choices.order)
  }
  if (choices.page && choices.page > 1) {
    query.set('page', String(choices.page))
  }
  // The commas in mine are easier to read, and valid, in a query string.
  const qs = query.toString().replace(/%2C/g, ',')
  return qs ? `${base}?${qs}` : base
}

// The list's header tabs: Latest and Top sort it, and Unread and New are the
// personal lists. They replace each other, so a sort leaves a personal list,
// and the category, track and "mine" choices stay.
export function threadListTabPath(
  tab: ThreadOrder | PersonalThreadFilter,
  current: Pick<ThreadListChoices, 'category' | 'track' | 'mine'>
): string {
  if (tab === 'unread' || tab === 'new') {
    return threadListPath({ ...current, filter: tab })
  }
  return threadListPath({ ...current, order: tab, filter: null })
}

export function searchPath(
  params: {
    q?: string
    category?: string | null
    track?: string | null
    resolved?: boolean
    after?: string | null
    before?: string | null
  } = {}
): string {
  const query = new URLSearchParams()
  if (params.q) {
    query.set('q', params.q)
  }
  if (params.category) {
    query.set('category', params.category)
  }
  if (params.track) {
    query.set('track', params.track)
  }
  if (params.resolved) {
    query.set('resolved', '1')
  }
  if (params.after) {
    query.set('after', params.after)
  }
  if (params.before) {
    query.set('before', params.before)
  }
  const qs = query.toString()
  return qs ? `/forum/search?${qs}` : '/forum/search'
}

// Adds ?page= to a path, leaving it off for page 1 so each page has one URL.
export function withPage(path: string, page: number): string {
  if (page <= 1) {
    return path
  }
  return `${path}${path.includes('?') ? '&' : '?'}page=${page}`
}
