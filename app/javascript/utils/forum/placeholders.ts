import { ForumRequestError } from './errors'
import type {
  ForumThread,
  ForumUser,
  MineFilter,
  ThreadStatus,
} from '@/components/forum/types'

/**
 * TODO: DO NOT MERGE until everything in this file is replaced.
 *
 * The designs show these, and the server doesn't send them yet, so the values
 * are made up. "Before we merge" in docs/context/forum.md lists what each one
 * needs. Delete this file when the last one is real.
 */

// The counts in the "Filter" dropdown.
export const PLACEHOLDER_MINE_COUNTS: Record<MineFilter, number> = {
  started: 2,
  involved: 5,
  watching: 3,
}
export const PLACEHOLDER_STATUS_COUNTS: Record<ThreadStatus, number> = {
  unsolved: 6,
  solved: 4,
}

// How many other people are watching a thread.
export const PLACEHOLDER_OTHER_WATCHERS = 3

// Who is a maintainer or a super-mentor. These are development seed users.
export const PLACEHOLDER_ROLES: Record<
  string,
  'Maintainer' | 'Super-mentor' | undefined
> = {
  alice: 'Super-mentor',
  bob: 'Maintainer',
}

// A track's or exercise's icon, guessed from its slug. A few exercises have
// another exercise's icon, and theirs will be missing.
export function placeholderIconUrl(
  kind: 'tracks' | 'exercises',
  slug: string
): string {
  return `https://assets.exercism.org/${kind}/${slug}.svg`
}

// Who marked the answer. A moderator can mark it too, and we don't record who.
export function placeholderMarkedBy(thread: ForumThread): ForumUser | null {
  return thread.author
}

// Moving posts to a new or another thread. The server can't do it yet, so it
// always fails with this message.
export interface PostsMove {
  postIds: number[]
  to: { threadId: number } | { title: string; categoryId: string }
}

export async function placeholderMovePosts(
  _threadId: number,
  _move: PostsMove
): Promise<{ path: string }> {
  throw new ForumRequestError(
    "Moving posts isn't built yet, so nothing has moved."
  )
}
