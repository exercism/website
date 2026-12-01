import React from 'react'
import { router } from '@inertiajs/react'
import { Composer } from '@/components/forum/composer/Composer'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import type { PostsNewProps } from '@/components/forum/types'
import { threadPath } from '@/utils/forum/urls'

export default function New({ thread, reply_to, draft }: PostsNewProps) {
  return (
    <>
      <ForumHead title="Reply" noIndex />
      <Composer
        target={{ kind: 'reply', thread, replyTo: reply_to ?? undefined }}
        draft={draft}
        variant="standalone"
        onClose={() => router.visit(threadPath(thread))}
      />
    </>
  )
}

New.layout = forumLayout
