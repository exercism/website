import React from 'react'
import type { ForumUser } from '@/components/forum/types'
import { PLACEHOLDER_ROLES } from '@/utils/forum/placeholders'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './RoleTag.module.css'

export function isStaff({ flair }: Pick<ForumUser, 'flair'>): boolean {
  return flair === 'staff' || flair === 'founder'
}

// Shown beside the name of staff, maintainers and super-mentors.
export function RoleTag({
  user,
  large = false,
}: {
  user: Pick<ForumUser, 'flair' | 'handle'>
  // The size in a post's header, to match the Answer tag.
  large?: boolean
}) {
  const { t } = useAppTranslation('components/forum/common/RoleTag.tsx')
  const tag = `${styles.tag} ${large ? styles.large : ''}`
  if (isStaff(user)) {
    return <span className={`${tag} ${styles.staff}`}>{t('staff')}</span>
  }
  const role = PLACEHOLDER_ROLES[user.handle]
  if (!role) {
    return null
  }
  return (
    <span
      className={`${tag} ${
        role === 'Maintainer' ? styles.maintainer : styles.superMentor
      }`}
    >
      {role}
    </span>
  )
}
