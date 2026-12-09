import i18n from '@/i18n/i18n'
import { ForumRequestError } from './errors'

/**
 * TODO: DO NOT MERGE until everything in this file is replaced.
 *
 * The designs show these, and the server doesn't send them yet, so the values
 * are made up. "Before we merge" in docs/context/forum.md lists what each one
 * needs. Delete this file when the last one is real.
 */

// Who is a maintainer or a super-mentor. These are development seed users.
export const PLACEHOLDER_ROLES: Record<
  string,
  'Maintainer' | 'Super-mentor' | undefined
> = {
  alice: 'Super-mentor',
  bob: 'Maintainer',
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
    i18n.t('utils/forum/placeholders.ts:moveNotBuilt')
  )
}
