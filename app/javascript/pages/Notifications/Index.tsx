import React from 'react'
import NotificationsList, {
  type Links,
} from '@/components/notifications/NotificationsList'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'
import type { Request } from '@/hooks/request-query'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { useHydrated } from '@/inertia/useHydrated'

type Props = { request: Request; links: Links; meta: PageMeta }

// The list's text is translated with useAppTranslation, which can't run on the
// server yet (https://github.com/exercism/website/issues/13260), so the server
// renders a spinner in its place.
export default function Index({ request, links, meta }: Props): JSX.Element {
  const hydrated = useHydrated()

  return (
    <>
      <PageHead meta={meta} />
      <div id="page-notifications">
        <div className="lg-container">
          {hydrated ? (
            <NotificationsList request={request} links={links} />
          ) : (
            <div className="flex justify-center py-64">
              <GraphicalIcon
                icon="spinner"
                className="animate-spin-slow"
                width={28}
                height={28}
              />
            </div>
          )}
        </div>
      </div>
    </>
  )
}
