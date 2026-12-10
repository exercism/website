import React, { useEffect, useRef, useState } from 'react'
import { Link, router } from '@inertiajs/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { Avatar } from '@/components/common/Avatar'
import { MessageItem } from '@/components/conversations/MessageItem'
import { MuteToggle } from '@/components/conversations/MuteToggle'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { ReplyForm } from '@/components/conversations/ReplyForm'
import { ReadingTracker } from '@/components/conversations/ReadingTracker'
import { ChatMessages } from '@/components/conversations/ChatMessages'
import { useConversationList } from '@/hooks/conversations/use-conversation-list'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'
import type { ConversationChange } from '@/channels/conversationsChannel'
import {
  MessagesLayout,
  type MessagesListProps,
} from '@/components/conversations/MessagesLayout'
import type {
  Conversation,
  ConversationMessage,
  ConversationsCopy,
} from '@/components/conversations/types'
import { joinNames } from '@/utils/conversations/join-names'
import { LIST_PROPS } from '@/utils/conversations/list-props'
import { fetchJSON } from '@/utils/fetch-json'
import { reportError } from '@/utils/forum/report-error'
import styles from '../../components/conversations/Conversations.module.css'

// The open conversation's props, as Inertia::Conversations::Show names them.
const CONVERSATION_PROPS = ['conversation', 'messages', 'has_earlier_messages']
// How many earlier messages Jump to top asks for at once (the API's most).
const ALL_EARLIER = 500

type Props = MessagesListProps & {
  conversation: Conversation
  // The latest messages, and enough before them to reach the first new one.
  messages: ConversationMessage[]
  hasEarlierMessages: boolean
  // The latest message the viewer had read before opening the page. Later
  // messages from other people are new to them.
  lastReadMessageId: number
  meta: PageMeta
}

type OnChange = React.MutableRefObject<
  ((change: ConversationChange) => void) | undefined
>

export default function Show({
  conversation,
  messages,
  hasEarlierMessages,
  lastReadMessageId,
  meta,
  conversations,
  hasMoreConversations,
  ...rest
}: Props): JSX.Element {
  const list = useConversationList(
    conversations,
    hasMoreConversations,
    rest.links.conversations
  )
  // Set by the open conversation, to hear its changes.
  const onChange: OnChange = useRef(undefined)
  useConversationUpdates({
    openId: conversation.id,
    onOpenChanged: (change) => onChange.current?.(change),
    onListChanged: (ids) => ids.forEach(list.refresh),
    onReconnect: () =>
      router.reload({ only: [...LIST_PROPS, ...CONVERSATION_PROPS] }),
  })

  return (
    <>
      <PageHead meta={meta} />
      <MessagesLayout {...rest} list={list} currentId={conversation.id}>
        {/* Moving to another conversation keeps the list, and starts this
            afresh. */}
        <OpenConversation
          key={conversation.id}
          conversation={conversation}
          initialMessages={messages}
          hasEarlierMessages={hasEarlierMessages}
          lastReadMessageId={lastReadMessageId}
          copy={rest.copy}
          onChange={onChange}
          onReadingSaved={(unreadCount) =>
            list.setUnreadCount(conversation.id, unreadCount)
          }
        />
      </MessagesLayout>
    </>
  )
}

function OpenConversation({
  conversation,
  initialMessages,
  hasEarlierMessages,
  lastReadMessageId,
  copy,
  onChange,
  onReadingSaved,
}: {
  conversation: Conversation
  initialMessages: ConversationMessage[]
  hasEarlierMessages: boolean
  lastReadMessageId: number
  copy: ConversationsCopy
  onChange: OnChange
  onReadingSaved: (unreadCount: number) => void
}): JSX.Element {
  const [messages, setMessages] = useState(initialMessages)
  const [hasEarlier, setHasEarlier] = useState(hasEarlierMessages)
  const [messageCount, setMessageCount] = useState(conversation.messageCount)
  // The messages as they are now, so that a message that comes twice (from
  // the reply form and from the channel) counts once.
  const current = useRef(initialMessages)
  const removedIds = useRef(new Set<number>())
  const show = (next: ConversationMessage[]) => {
    current.current = next
    setMessages(next)
  }

  // Loaded again after the connection dropped.
  useEffect(() => {
    show(initialMessages)
    setHasEarlier(hasEarlierMessages)
    setMessageCount(conversation.messageCount)
  }, [initialMessages, hasEarlierMessages, conversation.messageCount])

  // The first message that was new when the page opened, and how many were
  // new. They stay marked until the viewer replies.
  const [firstNewId, setFirstNewId] = useState(
    () =>
      initialMessages.find(
        (message) => !message.isOwn && message.id > lastReadMessageId
      )?.id
  )
  const [newCount, setNewCount] = useState(
    () =>
      initialMessages.filter(
        (message) => !message.isOwn && message.id > lastReadMessageId
      ).length
  )

  const add = (message: ConversationMessage) => {
    if (current.current.some(({ id }) => id === message.id)) return

    show([...current.current, message].sort((a, b) => a.id - b.id))
    setMessageCount((count) => count + 1)
  }
  const replace = (updated: ConversationMessage) =>
    show(
      current.current.map((message) =>
        message.id === updated.id ? updated : message
      )
    )
  const remove = (id: number) => {
    if (removedIds.current.has(id)) return
    removedIds.current.add(id)

    // One before the first here is among the earlier messages not loaded.
    const first = current.current[0]
    const isHere = current.current.some((message) => message.id === id)
    if (isHere) show(current.current.filter((message) => message.id !== id))
    if (isHere || (first && id < first.id))
      setMessageCount((count) => count - 1)
  }
  const sent = (message: ConversationMessage) => {
    add(message)
    setFirstNewId(undefined)
    setNewCount(0)
  }

  const loadEarlier = async (limit?: number) => {
    const first = current.current[0]
    if (!first) return

    const params = new URLSearchParams({ before: String(first.id) })
    if (limit) params.set('limit', String(limit))
    try {
      const page = await fetchJSON<{
        messages: ConversationMessage[]
        meta: { hasMore: boolean }
      }>(`${conversation.links.messages}?${params}`, { method: 'GET' })
      const ids = new Set(current.current.map(({ id }) => id))
      show([
        ...page.messages.filter(({ id }) => !ids.has(id)),
        ...current.current,
      ])
      setHasEarlier(page.meta.hasMore)
    } catch (error) {
      reportError(error)
      throw error
    }
  }

  onChange.current = (change: ConversationChange) => {
    switch (change.change) {
      case 'message_created':
        return add(change.message)
      case 'message_updated':
        return replace(change.message)
      case 'message_deleted':
        return remove(change.messageId)
      default:
        router.reload({ only: CONVERSATION_PROPS })
    }
  }

  const { starter } = conversation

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
    messageCount === 1 ? copy.messageCountOne : copy.messageCount
  ).split('%{count}')

  return (
    <>
      <ReadingTracker
        url={conversation.links.reading}
        messages={messages}
        lastReadMessageId={lastReadMessageId}
        onSaved={onReadingSaved}
      />
      {/* A chat that scrolls with the page, with the header stuck to the top
          of the screen and the reply box to the bottom. */}
      <div className={styles.chatPanel}>
        <Link href={conversation.links.index} className={styles.back}>
          {copy.backToList}
        </Link>
        <ChatMessages
          messages={messages}
          hasEarlier={hasEarlier}
          onLoadEarlier={() => loadEarlier()}
          onLoadAllEarlier={() => loadEarlier(ALL_EARLIER)}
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
                    {startedAfter} <RelativeTime iso={starter.createdAt} long />
                  </div>
                ) : null}
              </div>
              {/* How many messages, and a soft tag with how many are new,
                    at the end of the card. */}
              <p className={styles.total}>
                {before}
                <strong>{messageCount}</strong>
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
              onSent={sent}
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
    </>
  )
}
