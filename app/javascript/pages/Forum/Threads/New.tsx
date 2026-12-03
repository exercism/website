import React from 'react'
import { router } from '@inertiajs/react'
import { Composer } from '@/components/forum/composer/Composer'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import type { ThreadsNewProps } from '@/components/forum/types'
import { forumPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'

export default function New({
  categories,
  tracks,
  draft,
  initialCategoryId,
  initialTrackSlug,
  initialExerciseSlug,
  meta,
}: ThreadsNewProps) {
  return (
    <>
      <PageHead meta={meta} />
      <Composer
        target={{
          kind: 'new-thread',
          categories,
          tracks,
          initialCategoryId: initialCategoryId ?? undefined,
          initialTrackSlug,
          initialExerciseSlug,
        }}
        draft={draft}
        variant="standalone"
        onClose={() => router.visit(forumPath())}
      />
    </>
  )
}

New.layout = forumLayout
