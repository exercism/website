import React from 'react'
import { PostDialog } from '@/components/forum/common/PostDialog'
import { CheckIcon, TrashLinesIcon } from '@/components/forum/icons'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import deleteStyles from '../forum/post/DeletePostModal.module.css'

// What a moderator is asked before an action, in the forum's dialog
// (PostDialog). A red one is for actions that remove or block something.
export type Confirmation = {
  // Who or what it's about, such as a handle, above the title.
  eyebrow?: string
  title: string
  description: string
  confirmLabel: string
  tone: 'red' | 'purple'
  onConfirm: () => void
}

export function ConfirmDialog({
  confirmation,
  onClose,
}: {
  confirmation: Confirmation | null
  onClose: () => void
}): JSX.Element {
  const { t } = useAppTranslation('components/moderation/ConfirmDialog.tsx')
  const isRed = confirmation?.tone === 'red'

  return (
    <PostDialog
      open={confirmation !== null}
      icon={isRed ? <TrashLinesIcon /> : <CheckIcon />}
      tone={confirmation?.tone ?? 'red'}
      eyebrow={confirmation?.eyebrow}
      title={confirmation?.title ?? ''}
      description={confirmation?.description ?? ''}
      cancelLabel={t('cancel')}
      onClose={onClose}
      button={
        <button
          type="button"
          className={
            isRed ? `btn-s ${deleteStyles.delete}` : 'btn-primary btn-s'
          }
          onClick={() => {
            onClose()
            confirmation?.onConfirm()
          }}
        >
          {confirmation?.confirmLabel}
        </button>
      }
    />
  )
}
