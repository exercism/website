import React from 'react'
import { Link } from '@inertiajs/react'
import { LocalTime } from '@/inertia/BrowserOnly'
import { People } from './People'
import type { ConversationSummary, ConversationsCopy } from './types'
import styles from './Conversations.module.css'

// The user's conversations, newest first. Conversations with unread messages
// are marked, and so are muted ones.
export function ConversationList({
  conversations,
  copy,
}: {
  conversations: ConversationSummary[]
  copy: ConversationsCopy
}): JSX.Element {
  if (conversations.length === 0)
    return <p className={styles.empty}>{copy.empty}</p>

  return (
    <ul className={styles.list}>
      {conversations.map((conversation) => (
        <li key={conversation.id}>
          {/* The messages pages share their layout settings (see
              Inertia::Conversations::Page), so this is an Inertia visit. */}
          <Link
            href={conversation.links.self}
            className={
              conversation.unreadCount > 0
                ? `${styles.row} ${styles.unread}`
                : styles.row
            }
          >
            <span className={styles.rowMain}>
              <People people={conversation.people} you={copy.you} />
              {conversation.latestMessage ? (
                <span className={styles.excerpt}>
                  @{conversation.latestMessage.authorHandle}:{' '}
                  {conversation.latestMessage.excerpt}
                </span>
              ) : null}
            </span>
            <span className={styles.rowMeta}>
              {conversation.lastMessageAt ? (
                <LocalTime
                  dateTime={conversation.lastMessageAt}
                  format="fromNow"
                />
              ) : null}
              {conversation.isMuted ? (
                <span className={styles.mutedTag}>{copy.muted}</span>
              ) : null}
              {conversation.unreadCount > 0 ? (
                <span className={styles.unreadCount} title={copy.unread}>
                  {conversation.unreadCount}
                </span>
              ) : null}
            </span>
          </Link>
        </li>
      ))}
    </ul>
  )
}
