import React from 'react'
import { useNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { Composer } from './Composer'
import { ComposerModal } from './ComposerModal'

export function NewThreadModal() {
  const { isOpen, defaults, newThread, close } = useNewThreadModal()

  return (
    <ComposerModal label="New thread" open={isOpen} onClose={close}>
      {newThread ? (
        <Composer
          target={{
            kind: 'new-thread',
            categories: newThread.categories,
            tracks: newThread.tracks,
            initialCategoryId: defaults.categoryId,
            initialTrackSlug: defaults.trackSlug,
            initialExerciseSlug: defaults.exerciseSlug,
          }}
          draft={newThread.draft}
          onClose={close}
          onPublished={close}
        />
      ) : (
        <LoadingSpinner label="Loading the composer" />
      )}
    </ComposerModal>
  )
}
