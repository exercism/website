import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { Trans } from 'react-i18next'

type ManageExistingSolutionProps = {
  numPublished: number
  numCommentsEnabled: number
  commentStatusPhrase: string
  enableAllMutation: () => void
  disableAllMutation: () => void
}

export function ManageExistingSolution({
  numPublished,
  commentStatusPhrase,
  disableAllMutation,
  enableAllMutation,
  numCommentsEnabled,
}: ManageExistingSolutionProps): JSX.Element | null {
  const { t } = useAppTranslation(
    'components/settings/comments-preference-form'
  )
  if (numPublished === 0) return null
  return (
    <div className="form-footer">
      <div className="flex flex-col items-start">
        <h3 className="text-h5 mb-4">
          {t('manageExistingSolutions.manageExistingSolutions')}
        </h3>
        <p className="text-p-base mb-12">
          <Trans
            ns="components/settings/comments-preference-form"
            i18nKey="manageExistingSolutions.canCommentOnPublishedSolutions"
            values={{ commentStatusPhrase }}
            components={[<span key="span" className="font-medium" />]}
          />
        </p>
        <div className="flex flex-wrap gap-12">
          <button
            onClick={() => enableAllMutation()}
            disabled={numCommentsEnabled === numPublished}
            className="btn-m btn-enhanced h-auto min-h-[48px] max-w-[100%] py-8 whitespace-normal"
          >
            {t('manageExistingSolutions.allowCommentsOnExistingSolutions')}
          </button>

          <button
            onClick={() => disableAllMutation()}
            disabled={numCommentsEnabled === 0}
            className="btn-m btn-enhanced h-auto min-h-[48px] max-w-[100%] py-8 whitespace-normal"
          >
            {t('manageExistingSolutions.disableCommentsOnExistingSolutions')}
          </button>
        </div>
      </div>
    </div>
  )
}
