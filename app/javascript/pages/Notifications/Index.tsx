import React from 'react'
import NotificationsList, {
  type Links,
} from '@/components/notifications/NotificationsList'
import type { Request } from '@/hooks/request-query'
import { PageHead, type PageMeta } from '@/inertia/PageHead'

type Props = { request: Request; links: Links; meta: PageMeta }

export default function Index({ request, links, meta }: Props): JSX.Element {
  return (
    <>
      <PageHead meta={meta} />
      <div id="page-notifications">
        <div className="lg-container">
          <NotificationsList request={request} links={links} />
        </div>
      </div>
    </>
  )
}
