import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import type { ConversationUser } from './types'
import styles from './Conversations.module.css'

// The other people in a conversation, as avatars and handles.
export function People({
  people,
  you,
}: {
  people: ConversationUser[]
  // Shown when nobody else is left in the conversation.
  you: string
}): JSX.Element {
  if (people.length === 0) return <span className={styles.handles}>{you}</span>

  return (
    <span className={styles.people}>
      <span className={styles.avatars}>
        {people.slice(0, 3).map((person) => (
          <Avatar
            key={person.handle}
            src={person.avatarUrl}
            handle={person.handle}
          />
        ))}
      </span>
      <span className={styles.handles}>
        {people.map((person) => `@${person.handle}`).join(', ')}
      </span>
    </span>
  )
}
