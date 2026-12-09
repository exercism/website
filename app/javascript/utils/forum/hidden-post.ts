import type { ForumPost } from '@/components/forum/types'

// Others don't see the post as normal (see PostModerationNote), so nobody can
// like it, quote it, reply to it, flag it or mark it as the answer. Others
// still see a reported post as normal, so it stays usable.
export function isModeratedPost(post: Pick<ForumPost, 'moderation'>): boolean {
  return !!post.moderation && post.moderation.state !== 'reported'
}

// A post that the viewer sees only as a message in its place: one pending
// moderation, or a deleted one for everyone but moderators.
export function isHiddenPost(
  post: Pick<ForumPost, 'isDeleted' | 'isBeingChecked' | 'author'>
): boolean {
  return !!post.isBeingChecked || (post.isDeleted && !post.author)
}
