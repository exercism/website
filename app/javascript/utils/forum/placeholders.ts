import type { ForumPost, ForumThread } from '@/components/forum/types'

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

// Undoing the deletion of a reply. The server can't restore a post yet, so this
// hands back the post as it was before it was deleted, and the thread with its
// counts put back, and nothing is saved. A reload shows the post as deleted.
export interface RestoredPost {
  post: ForumPost
  thread: ForumThread
}

export async function placeholderRestorePost(
  before: ForumPost,
  deleted: { thread: ForumThread }
): Promise<RestoredPost> {
  return {
    post: before,
    thread: {
      ...deleted.thread,
      postsCount: deleted.thread.postsCount + 1,
      likesCount: deleted.thread.likesCount + before.likesCount,
    },
  }
}

// When a moderator deleted a thread. The server doesn't record it yet, so this
// says it was when the thread was last posted in.
export function placeholderThreadDeletedAt(thread: ForumThread): string {
  return thread.lastPostedAt
}

// Restoring a deleted thread, for moderators. The server can't do it yet, so
// this hands back the thread as not deleted, and nothing is saved. A reload
// shows it as deleted again.
export async function placeholderRestoreThread(
  thread: ForumThread
): Promise<ForumThread> {
  return { ...thread, isDeleted: false }
}
