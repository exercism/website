import type { ForumUser } from '@/components/forum/types'
import i18n from '@/i18n/i18n'
import { assetUrl } from '@/utils/assets'

// Stands in for a user the viewer can't see, such as a thread's last poster
// once their account has been deleted.
export function userOrDeleted(user: ForumUser | null): ForumUser {
  return (
    user ?? {
      handle: i18n.t('utils/forum/users.ts:deletedUser'),
      avatarUrl: assetUrl('icons/avatar-placeholder.svg'),
      flairs: [],
      reputation: 0,
      profileUrl: null,
    }
  )
}
