import React from 'react'
import { Avatar } from '@/components/common/Avatar'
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
  if (users.length === 0) {
    return null
  }
  return (
    <ul
      className={styles.menu}
      style={position}
      role="listbox"
      aria-label="Mention a user"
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
            // Choosing with the mouse must not move focus out of the textarea.
            onMouseDown={(event) => {
              event.preventDefault()
              onChoose(user)
            }}
          >
            <Avatar src={user.avatar_url} className="w-[22px] h-[22px]" />
            <span>{user.handle}</span>
          </button>
        </li>
      ))}
    </ul>
  )
}
