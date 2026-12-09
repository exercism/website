import React from 'react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { ConversationList } from '@/components/conversations/ConversationList'
import { NewConversation } from '@/components/conversations/NewConversation'
import type {
  ConversationSummary,
  ConversationsCopy,
} from '@/components/conversations/types'
import styles from '../../components/conversations/Conversations.module.css'

type Props = {
  copy: ConversationsCopy
  conversations: ConversationSummary[]
  // Admins, maintainers, supermentors and moderators can start conversations.
  canStart: boolean
  isAdmin: boolean
  links: { create: string; recipients: string }
  meta: PageMeta
}

export default function Index({
  copy,
  conversations,
  canStart,
  isAdmin,
  links,
  meta,
}: Props): JSX.Element {
  return (
    <>
      <PageHead meta={meta} />
      <div className={styles.page}>
        <header className={styles.pageHeader}>
          <h1>{copy.title}</h1>
        </header>
        {canStart ? (
          <div className={styles.start}>
            <NewConversation copy={copy} links={links} isAdmin={isAdmin} />
          </div>
        ) : null}
        <ConversationList conversations={conversations} copy={copy} />
      </div>
    </>
  )
}
