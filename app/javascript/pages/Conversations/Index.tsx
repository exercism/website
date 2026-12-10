import React, { useEffect } from 'react'
import { router } from '@inertiajs/react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import {
  MessagesLayout,
  type MessagesListProps,
} from '@/components/conversations/MessagesLayout'
import { LoadingSpinner } from '@/components/forum/common/LoadingSpinner'
import { useMediaQuery } from '@/hooks/use-media-query'
import { useConversationUpdates } from '@/hooks/conversations/use-conversation-updates'

type Props = MessagesListProps & { meta: PageMeta }

// The conversations. A wide screen, with room for both sides, opens the latest
// conversation at once. A phone shows the list, and opens a conversation only
// when one is chosen, so nothing is marked as read before it is seen.
export default function Index({ meta, ...list }: Props): JSX.Element {
  const isWide = useMediaQuery('(min-width: 960px)')
  const latest = list.conversations[0]
  useConversationUpdates()

  useEffect(() => {
    if (isWide && latest) {
      router.visit(latest.links.self, { replace: true, preserveScroll: true })
    }
  }, [isWide, latest])

  return (
    <>
      <PageHead meta={meta} />
      <MessagesLayout {...list}>
        {latest ? <LoadingSpinner label={list.copy.title} /> : null}
      </MessagesLayout>
    </>
  )
}
