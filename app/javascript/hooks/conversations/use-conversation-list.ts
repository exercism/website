import { useCallback, useEffect, useRef, useState } from 'react'
import { fetchJSON } from '@/utils/fetch-json'
import { reportError } from '@/utils/forum/report-error'
import type { ConversationSummary } from '@/components/conversations/types'

export type ConversationList = {
  conversations: ConversationSummary[]
  hasMore: boolean
  isLoadingMore: boolean
  // Adds the next page to the end, as the reader scrolls down the list.
  loadMore: () => void
  // Loads one conversation again after it changed, and moves it to its place.
  // A conversation the viewer is no longer in leaves the list.
  refresh: (id: number) => void
  setUnreadCount: (id: number, unreadCount: number) => void
}

/**
 * The list of conversations down the side of the messages pages. The page
 * starts with the first page of them, and this loads the rest from the API as
 * the reader scrolls, and keeps each one up to date as it changes, without
 * loading the whole list again.
 */
export function useConversationList(
  initial: ConversationSummary[],
  initialHasMore: boolean,
  url: string
): ConversationList {
  const [conversations, setConversations] = useState(initial)
  const [hasMore, setHasMore] = useState(initialHasMore)
  const [isLoadingMore, setIsLoadingMore] = useState(false)
  const hasMoreRef = useRef(hasMore)
  hasMoreRef.current = hasMore
  // A load that started before the list was replaced doesn't add to it.
  const generation = useRef(0)

  useEffect(() => {
    generation.current += 1
    setConversations(initial)
    setHasMore(initialHasMore)
  }, [initial, initialHasMore])

  const last = conversations[conversations.length - 1]

  const loadMore = useCallback(() => {
    if (!hasMore || isLoadingMore || !last) return

    const started = generation.current
    setIsLoadingMore(true)
    fetchJSON<{
      conversations: ConversationSummary[]
      meta: { hasMore: boolean }
    }>(`${url}?after=${last.id}`, { method: 'GET' })
      .then((page) => {
        if (started !== generation.current) return

        setConversations((current) =>
          sorted([
            ...current,
            ...page.conversations.filter(
              ({ id }) =>
                !current.some((conversation) => conversation.id === id)
            ),
          ])
        )
        setHasMore(page.meta.hasMore)
      })
      .catch(reportError)
      .finally(() => setIsLoadingMore(false))
  }, [hasMore, isLoadingMore, last, url])

  const refresh = useCallback(
    (id: number) => {
      fetchJSON<{ conversation: ConversationSummary }>(`${url}/${id}`, {
        method: 'GET',
      })
        .then(({ conversation }) =>
          setConversations((current) => {
            const others = current.filter((existing) => existing.id !== id)
            // One that belongs among the pages not loaded yet waits for them.
            const lastLoaded = others[others.length - 1]
            if (
              hasMoreRef.current &&
              lastLoaded &&
              sorted([lastLoaded, conversation])[0] === lastLoaded
            )
              return others
            return sorted([...others, conversation])
          })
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

  return {
    conversations,
    hasMore,
    isLoadingMore,
    loadMore,
    refresh,
    setUnreadCount,
  }
}

// Newest message first, as Conversation::RetrieveForUser orders them.
function sorted(conversations: ConversationSummary[]): ConversationSummary[] {
  const time = (conversation: ConversationSummary) =>
    conversation.lastMessageAt
      ? Date.parse(conversation.lastMessageAt)
      : -Infinity
  return [...conversations].sort((a, b) => time(b) - time(a) || b.id - a.id)
}
