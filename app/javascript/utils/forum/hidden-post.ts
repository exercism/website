import type { ForumPost } from '@/components/forum/types'

// A post that the viewer sees only as a message in its place: a flagged one that a
// moderator is checking, or a deleted one for everyone but moderators.
export function isHiddenPost(
  post: Pick<ForumPost, 'isDeleted' | 'isBeingChecked' | 'author'>
): boolean {
  return !!post.isBeingChecked || (post.isDeleted && !post.author)
}
