import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'

type NoContentYetProps = {
  exerciseTitle: string
  contentType: string
  children: React.ReactNode
}
export function NoContentYet({
  exerciseTitle,
  contentType,
  children,
}: NoContentYetProps): JSX.Element {
  const { t } = useAppTranslation(
    'components/track/dig-deeper-components/no-content-yet'
  )
  return (
    <div className="dig-deeper-no-content">
      <div className="title">
        {t('noContentYet.thereAreNoContentTypeForExerciseTitle', {
          contentType,
          exerciseTitle,
        })}
      </div>
      <div className="body">{children}</div>
    </div>
  )
}
