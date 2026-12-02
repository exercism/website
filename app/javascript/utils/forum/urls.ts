import type { ForumCategoryRef } from '@/components/forum/types'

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

export function newThreadPath(category?: { id: number }): string {
  return category ? `/forum/new?category=${category.id}` : '/forum/new'
}

export function categoryPath(category: Pick<ForumCategoryRef, 'path'>): string {
  return `/forum/c/${category.path}`
}

export function tagPath(tag: string): string {
  return `/forum/tag/${encodeURIComponent(tag)}`
}

export function searchPath(
  params: {
    q?: string
    category?: string | null
    tag?: string | null
    resolved?: boolean
  } = {}
): string {
  const query = new URLSearchParams()
  if (params.q) {
    query.set('q', params.q)
  }
  if (params.category) {
    query.set('category', params.category)
  }
  if (params.tag) {
    query.set('tag', params.tag)
  }
  if (params.resolved) {
    query.set('resolved', '1')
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
