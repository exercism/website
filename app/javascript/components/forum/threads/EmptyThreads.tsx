import React from 'react'
import type {
  MineFilter,
  PersonalThreadFilter,
  ThreadStatus,
} from '@/components/forum/types'
import { signInPath } from '@/utils/forum/sign-in'
import { EyeIcon, MessagesIcon, SquareTickIcon } from '../icons'
import styles from './EmptyThreads.module.css'

interface EmptyThreadsProps {
  filter: PersonalThreadFilter | null
  mine: MineFilter[]
  status?: ThreadStatus | null
  // For a signed-out visitor: the list they chose, to open once they sign in.
  signInTo?: string
}

// What the list says when it has no threads, or when a signed-out visitor
// chooses a list that needs an account.
export function EmptyThreads({
  filter,
  mine,
  status = null,
  signInTo,
}: EmptyThreadsProps) {
  const { Icon, title, text } = signInTo
    ? signedOutContent(filter)
    : emptyContent(filter, mine, status)

  return (
    <div className={styles.empty} role="status">
      <span className={styles.icon}>
        <Icon />
      </span>
      <p className={styles.title}>{title}</p>
      <p className={styles.text}>{text}</p>
      {signInTo && (
        <div className={styles.actions}>
          <a href={signInPath(signInTo)} className="btn-primary btn-s">
            Log in
          </a>
          <a href="/users/sign_up" className="btn-default btn-s">
            Sign up
          </a>
        </div>
      )}
    </div>
  )
}

function signedOutContent(filter: PersonalThreadFilter | null) {
  switch (filter) {
    case 'unread':
      return {
        Icon: SquareTickIcon,
        title: 'Log in to see your unread threads',
        text: "We'll keep track of what you've read and show you the new replies.",
      }
    case 'new':
      return {
        Icon: MessagesIcon,
        title: "Log in to see what's new",
        text: 'This shows the threads started since your last visit.',
      }
    default:
      return {
        Icon: EyeIcon,
        title: 'Log in to see your threads',
        text: "Threads you start, reply to or watch will show here, so they're easy to find again.",
      }
  }
}

function emptyContent(
  filter: PersonalThreadFilter | null,
  mine: MineFilter[],
  status: ThreadStatus | null
) {
  // With "Filter" on too, the list can be empty because of either.
  if (mine.length > 0) {
    return {
      Icon: EyeIcon,
      title: 'None of your threads are here',
      text: 'Try another choice in Filter, or another tab or category.',
    }
  }
  if (status) {
    return {
      Icon: SquareTickIcon,
      title: `No ${status} threads here`,
      text: 'Try another choice in Filter, or another tab or category.',
    }
  }
  switch (filter) {
    case 'unread':
      return {
        Icon: SquareTickIcon,
        title: "You're all caught up",
        text: "There are no unread posts in threads you've read.",
      }
    case 'new':
      return {
        Icon: MessagesIcon,
        title: 'Nothing new yet',
        text: 'There are no new threads since your last visit.',
      }
    default:
      return {
        Icon: MessagesIcon,
        title: 'No threads here yet',
        text: 'No threads match these filters.',
      }
  }
}
