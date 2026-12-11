import React from 'react'
import { router } from '@inertiajs/react'
import { Composer } from '@/components/forum/composer/Composer'
import { LoadingSpinner } from '@/components/forum/common/LoadingSpinner'
import { ForumLayout } from '@/components/forum/layout/ForumLayout'
import type { PostsNewProps } from '@/components/forum/types'
import { threadPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'
import { useHydrated } from '@/inertia/useHydrated'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export default function New({ thread, replyTo, draft, meta }: PostsNewProps) {
  const { t } = useAppTranslation('pages/Forum/Posts/New.tsx')
  // The composer only works in the browser (CodeMirror, and shortcut labels
  // that depend on the user's platform), so the server renders a spinner in
  // its place, and so does the browser's first render, which hydrates it.
  const hydrated = useHydrated()

  return (
    <>
      <PageHead meta={meta} />
      {hydrated ? (
        <Composer
          target={{ kind: 'reply', thread, replyTo: replyTo ?? undefined }}
          draft={draft}
          variant="standalone"
          onClose={() => router.visit(threadPath(thread))}
        />
      ) : (
        <LoadingSpinner label={t('loading')} />
      )}
    </>
  )
}

New.layout = ForumLayout
