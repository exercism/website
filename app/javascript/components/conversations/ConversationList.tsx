import React from 'react'
import { Link } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { LIST_PROPS } from '@/utils/conversations/list-props'
import { ActionTip } from '../forum/common/ActionTip'
import { BellOffIcon } from '../forum/icons'
import type {
  ConversationSummary,
  ConversationUser,
  ConversationsCopy,
} from './types'
import styles from './Conversations.module.css'

// An envelope, from Lucide (https://lucide.dev), under the ISC licence.
export function MailIcon(): JSX.Element {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <rect width="20" height="16" x="2" y="4" rx="2" />
      <path d="m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7" />
    </svg>
  )
}

// The user's conversations, newest first. Conversations with unread messages
// are marked, and so are muted ones.
export function ConversationList({
  conversations,
  copy,
  canStart = false,
  currentId,
}: {
  conversations: ConversationSummary[]
  copy: ConversationsCopy
  // Whether the user can start a conversation, which the empty state mentions.
  canStart?: boolean
  // The open conversation, which is marked.
  currentId?: number
}): JSX.Element {
  if (conversations.length === 0)
    return (
      // In the forum's empty state style (forum/common/EmptyState.tsx).
      <div className={styles.empty} role="status">
        <span className={styles.emptyIcon}>
          <MailIcon />
        </span>
        <p className={styles.emptyTitle}>{copy.empty}</p>
        <p className={styles.emptyText}>
          {canStart ? copy.emptyTextCanStart : copy.emptyText}
        </p>
      </div>
    )

  return (
    <ul className={styles.list}>
      {conversations.map((conversation) => {
        const isCurrent = conversation.id === currentId
        const classes = [
          styles.row,
          conversation.unreadCount > 0 ? styles.unread : '',
          isCurrent ? styles.current : '',
        ]
        return (
          <li key={conversation.id}>
            {/* The messages pages share their layout settings (see
                Inertia::Conversations::Page), so this is an Inertia visit. */}
            {/* preserveScroll, so the link doesn't scroll the page to the
                top. The conversation scrolls to where it opens itself. The
                list keeps the pages it has loaded, so the visit leaves it
                out. */}
            <Link
              href={conversation.links.self}
              preserveScroll
              preserveState
              except={LIST_PROPS}
              className={classes.join(' ')}
              aria-current={isCurrent ? 'page' : undefined}
            >
              <Avatars
                people={conversation.people}
                latestHandle={conversation.latestMessage?.authorHandle}
              />
              <span className={styles.rowText}>
                <span className={styles.rowTop}>
                  <span className={styles.handles}>
                    {conversation.people.length === 0
                      ? copy.you
                      : conversation.people
                          .map((person) => person.handle)
                          .join(', ')}
                  </span>
                  {conversation.isMuted ? (
                    // The bell from the mute button, crossed out, with the
                    // forum's tooltip.
                    <ActionTip label={copy.muted}>
                      <span className={styles.mutedIcon}>
                        <BellOffIcon />
                        <span className="sr-only">{copy.muted}</span>
                      </span>
                    </ActionTip>
                  ) : null}
                </span>
                <span className={styles.rowBottom}>
                  {conversation.latestMessage ? (
                    <span className={styles.excerpt}>
                      {conversation.latestMessage.authorHandle}:{' '}
                      {conversation.latestMessage.excerpt}
                    </span>
                  ) : null}
                  {/* How many messages, in a purple circle when some are
                      new, and then it says how many are new. */}
                  {conversation.unreadCount > 0 ? (
                    <span className={styles.unreadCount} title={copy.unread}>
                      {conversation.unreadCount}
                    </span>
                  ) : (
                    <span
                      className={styles.messageCount}
                      title={(conversation.messageCount === 1
                        ? copy.messageCountOne
                        : copy.messageCount
                      ).replace('%{count}', String(conversation.messageCount))}
                    >
                      {conversation.messageCount}
                    </span>
                  )}
                </span>
              </span>
            </Link>
          </li>
        )
      })}
    </ul>
  )
}

// One other person's avatar. A group, with more than one other person, has a
// people icon instead, with whoever wrote the latest message small on its
// corner.
function Avatars({
  people,
  latestHandle,
}: {
  people: ConversationUser[]
  latestHandle?: string
}): JSX.Element {
  // The viewer isn't in people, so their own latest message shows whoever is
  // first.
  const latest =
    people.find((person) => person.handle === latestHandle) ?? people[0]
  if (people.length <= 1)
    return (
      <span className={styles.pile}>
        {latest ? <Avatar src={latest.avatarUrl} /> : null}
      </span>
    )

  return (
    <span className={styles.pile}>
      <span className={styles.groupIcon} aria-hidden="true">
        <GroupIcon />
      </span>
      {latest ? (
        <span className={styles.latestAvatar}>
          <Avatar src={latest.avatarUrl} />
        </span>
      ) : null}
    </span>
  )
}

// Three people, for a group. User Group, from Streamline's Plump set
// (https://streamlinehq.com). The person in front is the text's colour, and
// the two behind are a light tint of it.
function GroupIcon(): JSX.Element {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 48 48"
      aria-hidden="true"
    >
      <path
        fill="var(--icon-light)"
        fillRule="evenodd"
        clipRule="evenodd"
        d="M10.468 37.2377c3.3259 -0.0239 5.3045 -0.1658 6.4808 -0.3168 0.6589 -0.0846 1.2181 -0.4023 1.5762 -0.9009 0.3576 -0.498 0.4811 -1.1301 0.3572 -1.7817 -0.4639 -2.4405 -1.8852 -4.545 -3.8629 -5.9289 -2.3052 1.949 -3.9432 4.6411 -4.5254 7.7038 -0.0796 0.4188 -0.0876 0.8319 -0.0259 1.2245Zm5.5665 -13.0154c0.3396 -0.831 0.5268 -1.7408 0.5268 -2.6946 0 -2.2157 -1.0103 -4.1948 -2.5944 -5.4998 -0.108 0.5945 -0.1644 1.207 -0.1644 1.8328 0 2.3441 0.7917 4.5021 2.1212 6.2209 0.0365 0.0472 0.0735 0.0942 0.1108 0.1407Zm-4.8263 -9.5934c-0.2604 1.034 -0.3987 2.1167 -0.3987 3.2318 0 2.9575 0.9742 5.6858 2.6139 7.881 -2.985 2.3941 -5.12543 5.795 -5.86957 9.7101 -0.11098 0.5839 -0.14598 1.1816 -0.09859 1.7746 -2.72771 -0.0425 -4.42257 -0.1704 -5.47509 -0.3055 -0.65889 -0.0846 -1.218167 -0.4023 -1.57618 -0.9009 -0.3576344 -0.498 -0.4810923 -1.1301 -0.3572472 -1.7817C0.625731 31.1921 2.69645 28.6695 5.47886 27.4181c-1.87964 -1.2796 -3.11545 -3.4399 -3.11545 -5.8904 0 -3.9298 3.1783 -7.1156 7.09893 -7.1156 0.60246 0 1.18736 0.0752 1.74586 0.2168Zm22.7211 1.4824c-1.5268 1.3051 -2.495 3.2474 -2.495 5.4164 0 0.9173 0.1732 1.7939 0.4884 2.5989 0.0123 -0.0158 0.0246 -0.0315 0.0368 -0.0473 1.3284 -1.7184 2.1194 -3.8756 2.1194 -6.2186 0 -0.5965 -0.0512 -1.1811 -0.1496 -1.7494Zm-1.0101 12.2415c2.2783 1.9454 3.8965 4.6203 4.4743 7.6604 0.0796 0.4185 0.0877 0.8313 0.0261 1.2236 -3.2583 -0.0262 -5.2056 -0.1666 -6.3686 -0.3159 -0.6588 -0.0846 -1.2181 -0.4023 -1.5761 -0.9009 -0.3577 -0.498 -0.4811 -1.1301 -0.3573 -1.7817 0.4591 -2.4152 1.8559 -4.5013 3.8016 -5.8855Zm3.761 -13.6958c0.5907 -0.1597 1.212 -0.2449 1.853 -0.2449 3.9207 0 7.099 3.1858 7.099 7.1156 0 2.4498 -1.2351 4.6095 -3.1138 5.8892 2.7837 1.251 4.8555 3.7742 5.4347 6.8214 0.1239 0.6516 0.0004 1.2837 -0.3572 1.7817 -0.3581 0.4986 -0.9173 0.8163 -1.5762 0.9009 -1.0669 0.1369 -2.7939 0.2665 -5.5876 0.3072 0.0476 -0.5936 0.0126 -1.1919 -0.0985 -1.7763 -0.7444 -3.9167 -2.8863 -7.3189 -5.8733 -9.7131 1.6383 -2.1948 2.6116 -4.9219 2.6116 -7.878 0 -1.105 -0.1358 -2.1782 -0.3917 -3.2037Z"
      />
      <path
        fill="currentColor"
        d="M23.9407 7.69824c-5.5991 0 -10.1382 4.54966 -10.1382 10.16196 0 3.4998 1.7649 6.585 4.4493 8.4123 -3.9737 1.7872 -6.9309 5.3898 -7.7578 9.7403 -0.1769 0.9305 -0.0006 1.8331 0.5102 2.5444 0.5113 0.7121 1.31 1.1658 2.251 1.2866 1.8424 0.2365 5.0629 0.4575 10.6886 0.4575 5.6256 0 8.8462 -0.221 10.6886 -0.4575 0.941 -0.1208 1.7397 -0.5745 2.251 -1.2866 0.5107 -0.7113 0.687 -1.6139 0.5102 -2.5444 -0.8272 -4.3519 -3.786 -7.9553 -7.7615 -9.7419 2.683 -1.8276 4.4469 -4.912 4.4469 -8.4107 0 -5.6123 -4.5391 -10.16196 -10.1383 -10.16196Z"
      />
    </svg>
  )
}
