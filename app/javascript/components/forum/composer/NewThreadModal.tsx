import React from 'react'
import { useNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { Composer } from './Composer'
import { ComposerModal } from './ComposerModal'

export function NewThreadModal() {
  const { isOpen, categoryId, newThread, close } = useNewThreadModal()

  return (
    <ComposerModal label="New thread" open={isOpen} onClose={close}>
      {newThread ? (
        <Composer
          target={{
            kind: 'new-thread',
            categories: newThread.categories,
            tagSuggestions: newThread.tag_suggestions,
            initialCategoryId: categoryId,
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
