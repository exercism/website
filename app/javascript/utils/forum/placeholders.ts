import type { ForumPost } from '@/components/forum/types'

/**
 * TODO: DO NOT MERGE until everything in this file is replaced.
 *
 * The designs show these, and the server doesn't send them yet, so the values
 * are made up. "Before we merge" in docs/context/forum.md lists what each one
 * needs. Delete this file when the last one is real.
 */

// The numbers of a thread's posts that a moderator has to decide on: flagged,
// by an author in purgatory, or reported. The server doesn't send the whole
// thread's list yet, so this finds them among the posts on the page, and
// misses any on the thread's other pages.
const STATES_TO_CHECK = ['flagged', 'author_in_purgatory', 'reported']

export function placeholderPostsToCheck(pagePosts: ForumPost[]): number[] {
  return pagePosts
    .filter(
      (post) =>
        post.moderation !== null &&
        STATES_TO_CHECK.includes(post.moderation.state)
    )
    .map((post) => post.number)
}
