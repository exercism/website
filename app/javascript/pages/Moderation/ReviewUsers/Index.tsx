import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { ModerationLayout } from '@/components/moderation/ModerationLayout'
import { Queue } from '@/components/moderation/Queue'
import { UserCard } from '@/components/moderation/UserCard'
import type { UserToCheck } from '@/components/moderation/types'

type Props = {
  users: { inPurgatory: UserToCheck[]; flagged: UserToCheck[] }
  meta: PageMeta
}

export default function Index({ users, meta }: Props): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/ReviewUsers/Index.tsx')
  const queue = [...users.inPurgatory, ...users.flagged]

  return (
    <>
      <PageHead meta={meta} />
      <h1>{t('heading')}</h1>
      <p className="intro">{t('intro')}</p>

      <Queue
        items={queue}
        itemKey={(user) => user.links.dismiss ?? user.handle}
        noun="user"
      >
        {(user) => <UserCard user={user} />}
      </Queue>
    </>
  )
}

Index.layout = ModerationLayout
