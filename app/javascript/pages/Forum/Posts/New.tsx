import React from 'react'
import { router } from '@inertiajs/react'
import { Composer } from '@/components/forum/composer/Composer'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import type { PostsNewProps } from '@/components/forum/types'
import { threadPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'

export default function New({ thread, replyTo, draft, meta }: PostsNewProps) {
  return (
    <>
      <PageHead meta={meta} />
      <Composer
        target={{ kind: 'reply', thread, replyTo: replyTo ?? undefined }}
        draft={draft}
        variant="standalone"
        onClose={() => router.visit(threadPath(thread))}
      />
    </>
  )
}

New.layout = forumLayout
