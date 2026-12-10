import React, { useEffect } from 'react'
import { router } from '@inertiajs/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import {
  MessagesLayout,
  type MessagesListProps,
} from '@/components/conversations/MessagesLayout'
import { LoadingSpinner } from '@/components/forum/common/LoadingSpinner'
import { useMediaQuery } from '@/hooks/use-media-query'
import { useConversationList } from '@/hooks/conversations/use-conversation-list'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'
import { LIST_PROPS } from '@/utils/conversations/list-props'

type Props = MessagesListProps & { meta: PageMeta }

// The conversations. A wide screen, with room for both sides, opens the latest
// conversation at once. A phone shows the list, and opens a conversation only
// when one is chosen, so nothing is marked as read before it is seen.
export default function Index({
  meta,
  conversations,
  hasMoreConversations,
  ...rest
}: Props): JSX.Element {
  const isWide = useMediaQuery('(min-width: 960px)')
  const list = useConversationList(
    conversations,
    hasMoreConversations,
    rest.links.conversations
  )
  const latest = list.conversations[0]
  useConversationUpdates({
    onListChanged: (ids) => ids.forEach(list.refresh),
    onReconnect: () => router.reload({ only: LIST_PROPS }),
  })

  useEffect(() => {
    if (isWide && latest) {
      router.visit(latest.links.self, { replace: true, preserveScroll: true })
    }
  }, [isWide, latest])

  return (
    <>
      <PageHead meta={meta} />
      <MessagesLayout {...rest} list={list}>
        {latest ? <LoadingSpinner label={rest.copy.title} /> : null}
      </MessagesLayout>
    </>
  )
}
