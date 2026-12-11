import React from 'react'
import { ForumLayout } from '@/components/forum/layout/ForumLayout'
import { ThreadView } from '@/components/forum/thread/ThreadView'
import type { ThreadsShowProps } from '@/components/forum/types'
import { PageHead } from '@/inertia/PageHead'

export default function Show(props: ThreadsShowProps) {
  const { meta } = props

  return (
    <>
      <PageHead meta={meta} />
      <ThreadView {...props} />
    </>
  )
}

Show.layout = ForumLayout
