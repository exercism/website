import React from 'react'
import { router } from '@inertiajs/react'
import { Composer } from '@/components/forum/composer/Composer'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import type { ThreadsNewProps } from '@/components/forum/types'
import { forumPath } from '@/utils/forum/urls'

export default function New({
  categories,
  tag_suggestions,
  draft,
  initial_category_id,
}: ThreadsNewProps) {
  return (
    <>
      <ForumHead title="New thread" noIndex />
      <Composer
        target={{
          kind: 'new-thread',
          categories,
          tagSuggestions: tag_suggestions,
          initialCategoryId: initial_category_id ?? undefined,
        }}
        draft={draft}
        variant="standalone"
        onClose={() => router.visit(forumPath())}
      />
    </>
  )
}

New.layout = forumLayout
