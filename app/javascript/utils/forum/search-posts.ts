import type { ForumPost } from '@/components/forum/types'
import { excerptFromHtml } from './excerpt'
import { isHiddenPost } from './hidden-post'
import { userOrDeleted } from './users'

const CONTEXT = 30

export interface PostMatch {
  number: number
  handle: string
  // The text around the first word that was found.
  excerpt: string
}

// The posts with every word of the search in their text or their author's
// handle. Capital letters don't matter.
export function searchPosts(posts: ForumPost[], search: string): PostMatch[] {
  const words = search.toLowerCase().split(/\s+/).filter(Boolean)
  if (words.length === 0) {
    return []
  }
  return posts.flatMap((post) => {
    if (post.isDeleted || isHiddenPost(post)) {
      return []
    }
    const { handle } = userOrDeleted(post.author)
    const text = excerptFromHtml(post.contentHtml, Infinity)
    const searched = `${text} ${handle}`.toLowerCase()
    return words.every((word) => searched.includes(word))
      ? [
          {
            number: post.number,
            handle,
            excerpt: excerptAround(text, words[0]),
          },
        ]
      : []
  })
}

function excerptAround(text: string, word: string): string {
  const found = Math.max(text.toLowerCase().indexOf(word), 0)
  const start = found > CONTEXT ? text.lastIndexOf(' ', found - CONTEXT) + 1 : 0
  return `${start > 0 ? '…' : ''}${text.slice(start, start + 120)}`
}
