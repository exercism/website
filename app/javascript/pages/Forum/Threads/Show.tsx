import React from 'react'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { ThreadView } from '@/components/forum/thread/ThreadView'
import type { ThreadsShowProps } from '@/components/forum/types'

export default function Show(props: ThreadsShowProps) {
  return (
    <>
      <ForumHead
        title={props.thread.title}
        canonicalPath={props.thread.links.self}
      />
      <ThreadView {...props} />
    </>
  )
}

Show.layout = forumLayout
