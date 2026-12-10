import { useCallback, useEffect, useState } from 'react'
import { fetchJSON } from '@/utils/fetch-json'
import { reportError } from '@/utils/forum/report-error'
import type { ConversationSummary } from '@/components/conversations/types'

export type ConversationList = {
  conversations: ConversationSummary[]
  // Loads one conversation again after it changed, and moves it to its place.
  // A conversation the viewer is no longer in leaves the list.
  refresh: (id: number) => void
  setUnreadCount: (id: number, unreadCount: number) => void
}

/**
 * The list of conversations down the side of the messages pages. It keeps
 * each one up to date as it changes, without loading the whole list again.
 */
export function useConversationList(
  initial: ConversationSummary[],
  url: string
): ConversationList {
  const [conversations, setConversations] = useState(initial)

  useEffect(() => setConversations(initial), [initial])

  const refresh = useCallback(
    (id: number) => {
      fetchJSON<{ conversation: ConversationSummary }>(`${url}/${id}`, {
        method: 'GET',
      })
        .then(({ conversation }) =>
          setConversations((current) =>
            sorted([
              ...current.filter((existing) => existing.id !== id),
              conversation,
            ])
          )
        )
        .catch((error: unknown) => {
          if (error instanceof Response && error.status === 404) {
            setConversations((current) =>
              current.filter((existing) => existing.id !== id)
            )
          } else {
            reportError(error)
          }
        })
    },
    [url]
  )

  const setUnreadCount = useCallback(
    (id: number, unreadCount: number) =>
      setConversations((current) =>
        current.map((conversation) =>
          conversation.id === id
            ? { ...conversation, unreadCount }
            : conversation
        )
      ),
    []
  )

  return { conversations, refresh, setUnreadCount }
}

// Newest message first, as Conversation::RetrieveForUser orders them.
function sorted(conversations: ConversationSummary[]): ConversationSummary[] {
  const time = (conversation: ConversationSummary) =>
    conversation.lastMessageAt
      ? Date.parse(conversation.lastMessageAt)
      : -Infinity
  return [...conversations].sort((a, b) => time(b) - time(a) || b.id - a.id)
}
