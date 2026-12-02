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
    solved?: boolean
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
  if (params.solved) {
    query.set('solved', '1')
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

// Where the forum's forms are sent.

export function threadsPath(): string {
  return '/forum/threads'
}

export function deleteThreadPath(thread: { id: number }): string {
  return `/forum/threads/${thread.id}`
}

export function threadPostsPath(thread: { id: number }): string {
  return `/forum/threads/${thread.id}/posts`
}

export function threadSolutionPath(thread: { id: number }): string {
  return `/forum/threads/${thread.id}/solution`
}

export function postPath(post: { id: number }): string {
  return `/forum/posts/${post.id}`
}
