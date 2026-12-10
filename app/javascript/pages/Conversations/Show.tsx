import React, { useEffect, useState } from 'react'
import { Link } from '@inertiajs/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { Avatar } from '@/components/common/Avatar'
import { MessageItem } from '@/components/conversations/MessageItem'
import { MuteToggle } from '@/components/conversations/MuteToggle'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { ReplyForm } from '@/components/conversations/ReplyForm'
import { ReadingTracker } from '@/components/conversations/ReadingTracker'
import { ChatMessages } from '@/components/conversations/ChatMessages'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'
import {
  MessagesLayout,
  type MessagesListProps,
} from '@/components/conversations/MessagesLayout'
import type {
  Conversation,
  ConversationMessage,
} from '@/components/conversations/types'
import { joinNames } from '@/utils/conversations/join-names'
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
  useConversationUpdates(conversation.id)

  // The first message started the conversation.
  const starter = messages[0]

  // The viewer, then everyone else: "you and alice", "you, alice and bob",
  // or in a big group the first three and how many others.
  const names = [
    copy.youInList,
    ...conversation.people.map((person) => person.handle),
  ]
  const allNames = joinNames(names, copy.and)
  const shownNames =
    names.length > 5
      ? `${names.slice(0, 3).join(', ')} ${copy.andOthers.replace(
          '%{count}',
          String(names.length - 3)
        )}`
      : allNames

  // "Started by %{handle}", split around the handle.
  const [startedBefore, startedAfter = ''] = copy.startedBy.split('%{handle}')

  // "%{count} messages", with the number in bold.
  const [before, after] = (
    messages.length === 1 ? copy.messageCountOne : copy.messageCount
  ).split('%{count}')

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
  // The messages may have loaded again with this one before the reply form
  // hears back.
  const add = (message: ConversationMessage) =>
    setMessages((current) =>
      current.some(({ id }) => id === message.id)
        ? current
        : [...current, message]
    )

  return (
    <>
      <PageHead meta={meta} />
      <ReadingTracker
        key={conversation.id}
        url={conversation.links.reading}
        messages={messages}
        lastReadMessageId={lastReadMessageId}
      />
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
                <div className={styles.headerText}>
                  {/* Under the page's heading. */}
                  {/* One line. A big group names three people and how many
                      others, and its tooltip names everyone. */}
                  <h2 className={styles.handles} title={allNames}>
                    <span className={styles.conversationWith}>
                      {copy.conversationWith}{' '}
                    </span>
                    {shownNames}
                  </h2>
                  {starter ? (
                    // "Started by", then the starter's small avatar and handle.
                    // A div, as the avatar is a div, which can't be inside a
                    // paragraph in server-rendered HTML.
                    <div className={styles.started}>
                      {startedBefore}
                      <span className={styles.starter}>
                        <Avatar
                          src={starter.author.avatarUrl}
                          handle={starter.author.handle}
                        />
                        {starter.author.handle}
                      </span>
                      {startedAfter}{' '}
                      <RelativeTime iso={starter.createdAt} long />
                    </div>
                  ) : null}
                </div>
                {/* How many messages, and a soft tag with how many are new,
                    at the end of the card. */}
                <p className={styles.total}>
                  {before}
                  <strong>{messages.length}</strong>
                  {after}
                  {newCount > 0 ? (
                    <span className={styles.newCount}>
                      {copy.newCount.replace('%{count}', String(newCount))}
                    </span>
                  ) : null}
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
