import React, { useEffect, useState } from 'react'
import { Link } from '@inertiajs/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { People } from '@/components/conversations/People'
import { MessageItem } from '@/components/conversations/MessageItem'
import { MuteToggle } from '@/components/conversations/MuteToggle'
import { ReplyForm } from '@/components/conversations/ReplyForm'
import type {
  Conversation,
  ConversationMessage,
  ConversationsCopy,
} from '@/components/conversations/types'
import styles from '../../components/conversations/Conversations.module.css'

type Props = {
  copy: ConversationsCopy
  conversation: Conversation
  messages: ConversationMessage[]
  // The latest message the viewer had read before opening the page. Later
  // messages from other people are new to them.
  lastReadMessageId: number
  meta: PageMeta
}

export default function Show({
  copy,
  conversation,
  messages: initialMessages,
  lastReadMessageId,
  meta,
}: Props): JSX.Element {
  const [messages, setMessages] = useState(initialMessages)
  useEffect(() => setMessages(initialMessages), [initialMessages])

  const firstNewId = messages.find(
    (message) => !message.isOwn && message.id > lastReadMessageId
  )?.id

  const replace = (updated: ConversationMessage) =>
    setMessages((current) =>
      current.map((message) => (message.id === updated.id ? updated : message))
    )
  const remove = (id: number) =>
    setMessages((current) => current.filter((message) => message.id !== id))
  const add = (message: ConversationMessage) =>
    setMessages((current) => [...current, message])

  return (
    <>
      <PageHead meta={meta} />
      <div className={styles.page}>
        <Link href={conversation.links.index} className={styles.back}>
          {copy.backToList}
        </Link>
        <header className={styles.conversationHeader}>
          <h1>
            <People people={conversation.people} you={copy.you} />
          </h1>
          <MuteToggle
            url={conversation.links.mute}
            isMuted={conversation.isMuted}
            copy={copy}
          />
        </header>

        {messages.length === 0 ? (
          <p className={styles.empty}>{copy.noMessages}</p>
        ) : (
          <ol className={styles.messages}>
            {messages.map((message) => (
              <li key={message.id}>
                {message.id === firstNewId ? (
                  <div className={styles.newMarker}>{copy.newMessages}</div>
                ) : null}
                <MessageItem
                  message={message}
                  copy={copy}
                  onUpdated={replace}
                  onDeleted={remove}
                />
              </li>
            ))}
          </ol>
        )}

        <ReplyForm url={conversation.links.messages} copy={copy} onSent={add} />
      </div>
    </>
  )
}
