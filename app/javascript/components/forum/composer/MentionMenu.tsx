import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { ForumUser } from '@/components/forum/types'
import styles from './MentionMenu.module.css'

interface MentionMenuProps {
  users: ForumUser[]
  activeIndex: number
  position: { top: number; left: number }
  onChoose: (user: ForumUser) => void
}

export function MentionMenu({
  users,
  activeIndex,
  position,
  onChoose,
}: MentionMenuProps) {
  const { t } = useAppTranslation('components/forum/composer/MentionMenu.tsx')
  if (users.length === 0) {
    return null
  }
  return (
    <ul
      className={styles.menu}
      style={position}
      role="listbox"
      aria-label={t('label')}
    >
      {users.map((user, index) => (
        <li
          key={user.handle}
          role="option"
          aria-selected={index === activeIndex}
        >
          <button
            type="button"
            className={`${styles.option} ${
              index === activeIndex ? styles.active : ''
            }`}
            // Choosing with the mouse must not move focus out of the editor.
            onMouseDown={(event) => {
              event.preventDefault()
              onChoose(user)
            }}
          >
            <Avatar src={user.avatarUrl} className="w-[22px] h-[22px]" />
            <span>{user.handle}</span>
          </button>
        </li>
      ))}
    </ul>
  )
}
