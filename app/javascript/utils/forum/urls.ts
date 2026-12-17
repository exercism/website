import type {
  ForumCategoryRef,
  MineFilter,
  PersonalThreadFilter,
  ThreadOrder,
  ThreadState,
  ThreadStatus,
} from '@/components/forum/types'
import { pathLocale } from '@/utils/inertia-paths'

// The forum's links keep the locale prefix of the page they're on, such as
// "/de", so a visitor on /de/forum stays in German. The server renders only
// English pages (see Forum::BaseController), which have no prefix.
export function localePrefix(): string {
  const locale =
    typeof window === 'undefined' ? null : pathLocale(window.location.pathname)

  return locale ? `/${locale}` : ''
}

export function forumPath(): string {
  return `${localePrefix()}/forum`
}

export function threadPath(
  thread: { slug: string; id: number },
  postNumber?: number
): string {
  const base = `${forumPath()}/t/${thread.slug}/${thread.id}`
  return postNumber && postNumber > 1 ? `${base}/${postNumber}` : base
}

// A thread with posts after the reader's reading opens at the first of them,
// whether or not they watch it.
export function threadRowPath(
  thread: { slug: string; id: number },
  state?: ThreadState
): string {
  return threadPath(
    thread,
    state && !state.isNew && state.hasNewerPosts
      ? (state.lastReadPostNumber ?? 0) + 1
      : undefined
  )
}

export function replyPath(
  thread: { slug: string; id: number },
  replyToPostNumber?: number
): string {
  const base = `${forumPath()}/t/${thread.slug}/${thread.id}/reply`
  return replyToPostNumber ? `${base}?to=${replyToPostNumber}` : base
}

// What the composer starts with. The track and exercise are slugs, and the
// locale is a Translation thread's language, such as "pt-BR".
export interface NewThreadDefaults {
  categoryId?: string
  trackSlug?: string | null
  exerciseSlug?: string | null
  locale?: string | null
}

export function newThreadPath(defaults: NewThreadDefaults = {}): string {
  const query = new URLSearchParams()
  if (defaults.categoryId) {
    query.set('category', defaults.categoryId)
  }
  if (defaults.trackSlug) {
    query.set('track', defaults.trackSlug)
  }
  if (defaults.exerciseSlug) {
    query.set('exercise', defaults.exerciseSlug)
  }
  if (defaults.locale) {
    query.set('locale', defaults.locale)
  }
  const qs = query.toString()
  return qs ? `${forumPath()}/new?${qs}` : `${forumPath()}/new`
}

// A category's list is at /forum/<path>, such as /forum/programming or
// /forum/support/translation.
export function categoryPath(category: Pick<ForumCategoryRef, 'path'>): string {
  return `${forumPath()}/${category.path}`
}

// What the thread list shows. Everything is in the URL, and a filter that
// isn't set is left out, so each list has one URL. The category, track and
// exercise (or the language) are in the path, and the other choices in the
// query string.
export interface ThreadListChoices {
  category?: Pick<
    ForumCategoryRef,
    'path' | 'isTrackSpecific' | 'isLocaleSpecific'
  > | null
  // A track's slug, or "general" for threads about no track. It applies only
  // to a category about tracks.
  track?: string | null
  // An exercise's slug. It applies only with a track.
  exercise?: string | null
  // A language's code, such as "pt-BR". It applies only to a category about
  // languages (Translation).
  locale?: string | null
  mine?: MineFilter[]
  status?: ThreadStatus | null
  order?: ThreadOrder
  filter?: PersonalThreadFilter | null
  page?: number
}

export function threadListPath(choices: ThreadListChoices = {}): string {
  const query = new URLSearchParams()
  if (choices.mine && choices.mine.length > 0) {
    query.set('mine', choices.mine.join(','))
  }
  if (choices.status) {
    query.set('status', choices.status)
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
  const base = threadListBase(choices)
  return qs ? `${base}?${qs}` : base
}

// /forum/<category>/<track>/<exercise>, with "general" as the track for
// threads about no track, or /forum/<category>/<locale>.
function threadListBase({
  category,
  track,
  exercise,
  locale,
}: ThreadListChoices): string {
  if (!category) {
    return forumPath()
  }
  const parts = [categoryPath(category)]
  if (locale && category.isLocaleSpecific) {
    parts.push(locale)
  } else if (track && category.isTrackSpecific) {
    parts.push(track)
    if (exercise && track !== 'general') {
      parts.push(exercise)
    }
  }
  return parts.join('/')
}

// The list's header tabs: Latest and Top sort it, and Unread and New are the
// personal lists. They replace each other, so a sort leaves a personal list,
// and the category, track, "mine" and status choices stay.
export function threadListTabPath(
  tab: ThreadOrder | PersonalThreadFilter,
  current: Pick<
    ThreadListChoices,
    'category' | 'track' | 'exercise' | 'locale' | 'mine' | 'status'
  >
): string {
  if (tab === 'unread' || tab === 'new') {
    return threadListPath({ ...current, filter: tab })
  }
  return threadListPath({ ...current, order: tab, filter: null })
}

// The search's URL holds one q, with the words and the filters in it.
export function searchPath(params: { q?: string } = {}): string {
  return params.q
    ? `${forumPath()}/search?${new URLSearchParams({ q: params.q }).toString()}`
    : `${forumPath()}/search`
}

// Adds ?page= to a path, leaving it off for page 1 so each page has one URL.
export function withPage(path: string, page: number): string {
  if (page <= 1) {
    return path
  }
  return `${path}${path.includes('?') ? '&' : '?'}page=${page}`
}
