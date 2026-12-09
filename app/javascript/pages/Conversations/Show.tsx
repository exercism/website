import React, { useEffect, useState } from 'react'
import { Link } from '@inertiajs/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { Avatar } from '@/components/common/Avatar'
import { MessageItem } from '@/components/conversations/MessageItem'
import { MuteToggle } from '@/components/conversations/MuteToggle'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { ReplyForm } from '@/components/conversations/ReplyForm'
import { ChatMessages } from '@/components/conversations/ChatMessages'
import {
  MessagesLayout,
  type MessagesListProps,
} from '@/components/conversations/MessagesLayout'
import type {
  Conversation,
  ConversationMessage,
} from '@/components/conversations/types'
import styles from '../../components/conversations/Conversations.module.css'

type Props = MessagesListProps & {
  conversation: Conversation
  messages: ConversationMessage[]
  // The latest message the viewer had read before opening the page. Later
  // messages from other people are new to them.
  lastReadMessageId: number
  meta: PageMeta
}

export default function Show({
  conversation,
  messages: initialMessages,
  lastReadMessageId,
  meta,
  ...list
}: Props): JSX.Element {
  const { copy } = list
  const [messages, setMessages] = useState(initialMessages)
  useEffect(() => setMessages(initialMessages), [initialMessages])

  // The first message started the conversation.
  const starter = messages[0]
  // Their avatar, or someone in it if there are no messages yet.
  const starterUser = starter?.author ?? conversation.people[0]
  // "%{count} messages", with the number in bold.
  const [before, after] = copy.messageCount.split('%{count}')

  const firstNewId = messages.find(
    (message) => !message.isOwn && message.id > lastReadMessageId
  )?.id

  // How many were new when the page opened.
  const [newCount] = useState(
    () =>
      initialMessages.filter(
        (message) => !message.isOwn && message.id > lastReadMessageId
      ).length
  )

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
      <MessagesLayout {...list} currentId={conversation.id}>
        {/* A chat that scrolls with the page, with the header stuck to the
            top of the screen and the reply box to the bottom. */}
        <div className={styles.chatPanel}>
          <Link href={conversation.links.index} className={styles.back}>
            {copy.backToList}
          </Link>
          <ChatMessages
            messages={messages}
            firstNewId={firstNewId}
            copy={copy}
            header={
              <header className={styles.conversationHeader}>
                <span className={styles.starterAvatar}>
                  {starterUser ? (
                    <Avatar
                      src={starterUser.avatarUrl}
                      handle={starterUser.handle}
                    />
                  ) : null}
                </span>
                <div className={styles.headerText}>
                  {/* Under the page's heading. */}
                  <h2 className={styles.handles}>
                    <span className={styles.conversationWith}>
                      {copy.conversationWith}{' '}
                    </span>
                    {conversation.people.length === 0
                      ? copy.you
                      : conversation.people
                          .map((person) => person.handle)
                          .join(', ')}
                  </h2>
                  {starter ? (
                    <p className={styles.started}>
                      {copy.startedBy.replace(
                        '%{handle}',
                        starter.author.handle
                      )}{' '}
                      <RelativeTime iso={starter.createdAt} long />
                    </p>
                  ) : null}
                </div>
                {/* How many messages, at the end of the card. */}
                {newCount > 0 ? (
                  <span className={styles.newCount}>
                    {copy.newCount.replace('%{count}', String(newCount))}
                  </span>
                ) : null}
                <p className={styles.total}>
                  {before}
                  <strong>{messages.length}</strong>
                  {after}
                </p>
                <span className={styles.headerDivider} aria-hidden="true" />
                {/* Whether the viewer gets emails about it. */}
                <MuteToggle
                  url={conversation.links.mute}
                  isMuted={conversation.isMuted}
                  copy={copy}
                />
              </header>
            }
            footer={
              <ReplyForm
                url={conversation.links.messages}
                copy={copy}
                onSent={add}
              />
            }
            empty={<p className={styles.empty}>{copy.noMessages}</p>}
            renderMessage={(message) => (
              <MessageItem
                message={message}
                copy={copy}
                onUpdated={replace}
                onDeleted={remove}
              />
            )}
          />
        </div>
      </MessagesLayout>
    </>
  )
}
