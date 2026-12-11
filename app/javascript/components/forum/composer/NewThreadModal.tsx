import React from 'react'
import { useNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { Composer } from './Composer'
import { ComposerModal } from './ComposerModal'

export function NewThreadModal() {
  const { t } = useAppTranslation(
    'components/forum/composer/NewThreadModal.tsx'
  )
  const { isOpen, defaults, newThread, close } = useNewThreadModal()

  return (
    <ComposerModal label={t('label')} open={isOpen} onClose={close}>
      {newThread ? (
        <Composer
          target={{
            kind: 'new-thread',
            categories: newThread.categories,
            initialCategoryId: defaults.categoryId,
            initialTrackSlug: defaults.trackSlug,
            initialExerciseSlug: defaults.exerciseSlug,
            initialLocale: defaults.locale,
          }}
          draft={newThread.draft}
          onClose={close}
          onPublished={close}
        />
      ) : (
        <LoadingSpinner label={t('loading')} />
      )}
    </ComposerModal>
  )
}
