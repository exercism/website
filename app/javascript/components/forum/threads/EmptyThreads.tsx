import React from 'react'
import type {
  MineFilter,
  PersonalThreadFilter,
  ThreadStatus,
} from '@/components/forum/types'
import { signInPath, signUpPath } from '@/utils/forum/sign-in'
import { EmptyState } from '../common/EmptyState'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { EyeIcon, MessagesIcon, SquareTickIcon } from '../icons'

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
  const { t } = useAppTranslation('components/forum/threads/EmptyThreads.tsx')

  if (signInTo) {
    const { Icon, id } = signedOutContent(filter)
    return (
      <EmptyState
        Icon={Icon}
        title={t(`signedOut.${id}.title`)}
        text={t(`signedOut.${id}.text`)}
      >
        <a href={signInPath(signInTo)} className="btn-primary btn-s">
          {t('logIn')}
        </a>
        <a href={signUpPath()} className="btn-default btn-s">
          {t('signUp')}
        </a>
      </EmptyState>
    )
  }

  const { Icon, id } = emptyContent(filter, mine, status)
  return (
    <EmptyState
      Icon={Icon}
      title={t(`empty.${id}.title`)}
      text={t(`empty.${id}.text`)}
    />
  )
}

// Each id names its title and text in the i18n file.
function signedOutContent(filter: PersonalThreadFilter | null) {
  switch (filter) {
    case 'unread':
      return { Icon: SquareTickIcon, id: 'unread' }
    case 'new':
      return { Icon: MessagesIcon, id: 'new' }
    default:
      return { Icon: EyeIcon, id: 'mine' }
  }
}

function emptyContent(
  filter: PersonalThreadFilter | null,
  mine: MineFilter[],
  status: ThreadStatus | null
) {
  // With "Filter" on too, the list can be empty because of either.
  if (mine.length > 0) {
    return { Icon: EyeIcon, id: 'mine' }
  }
  if (status) {
    return { Icon: SquareTickIcon, id: status }
  }
  switch (filter) {
    case 'unread':
      return { Icon: SquareTickIcon, id: 'unread' }
    case 'new':
      return { Icon: MessagesIcon, id: 'new' }
    default:
      return { Icon: MessagesIcon, id: 'none' }
  }
}
