import React, { useEffect } from 'react'
import { router } from '@inertiajs/react'
import { LoadingSpinner } from '@/components/forum/common/LoadingSpinner'
import { ForumLayout } from '@/components/forum/layout/ForumLayout'
import type { ForumCategory, ThreadsNewProps } from '@/components/forum/types'
import { useNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { threadListPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'
import { useAppTranslation } from '@/i18n/useAppTranslation'

/**
 * The new-thread URL, for a direct visit or a link opened in a new tab. It shows
 * the thread list, with the new-thread modal open over it. The modal gets this
 * page's props, so it has nothing more to load.
 */
export default function New({
  categories,
  draft,
  initialCategoryId,
  initialTrackSlug,
  initialExerciseSlug,
  initialLocale,
  meta,
}: ThreadsNewProps) {
  const { t } = useAppTranslation('pages/Forum/Threads/New.tsx')
  useEffect(() => {
    router.visit(
      threadListPath({ category: findCategory(categories, initialCategoryId) }),
      {
        // Back goes to the page before this one.
        replace: true,
        onSuccess: () =>
          useNewThreadModal.setState({
            isOpen: true,
            defaults: {
              categoryId: initialCategoryId ?? undefined,
              trackSlug: initialTrackSlug,
              exerciseSlug: initialExerciseSlug,
              locale: initialLocale,
            },
            newThread: { categories, draft },
          }),
      }
    )
    // Only once, with the props the page opened with.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  return (
    <>
      <PageHead meta={meta} />
      <LoadingSpinner label={t('loading')} />
    </>
  )
}

function findCategory(
  categories: ForumCategory[],
  id: string | null
): ForumCategory | undefined {
  return categories
    .flatMap((category) => [category, ...(category.subcategories ?? [])])
    .find((category) => category.id === id)
}

New.layout = ForumLayout
