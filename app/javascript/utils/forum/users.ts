import type { ForumUser } from '@/components/forum/types'

// A thread's last poster is null once their account has been deleted.
const DELETED_USER: ForumUser = {
  handle: 'deleted-user',
  avatarUrl: 'https://assets.exercism.org/placeholders/user-avatar.svg',
  flair: null,
  reputation: '0',
  profileUrl: null,
}

export function userOrDeleted(user: ForumUser | null): ForumUser {
  return user ?? DELETED_USER
}
