import React from 'react'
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
  const queue = [...users.inPurgatory, ...users.flagged]

  return (
    <>
      <PageHead meta={meta} />
      <h1>Users to check</h1>
      <p className="intro">
        These users were flagged by our classifier or reported. A user in
        purgatory has everything they wrote shown to others as pending until you
        decide. Approve them if they&apos;re genuine, or disable them if
        they&apos;re spamming or abusive.
      </p>

      <Queue
        items={queue}
        itemKey={(user) => user.links.dismiss ?? user.handle}
        noun="user"
        emptyText="Nobody needs checking."
      >
        {(user) => <UserCard user={user} />}
      </Queue>
    </>
  )
}

Index.layout = ModerationLayout
