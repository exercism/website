import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// Opens the place on the site where the post is shown.
export function ContextLink({
  url,
}: {
  url: string | null
}): JSX.Element | null {
  const { t } = useAppTranslation('components/moderation/ContextLink.tsx')

  if (!url) return null

  return (
    <a href={url} target="_blank" rel="noopener noreferrer">
      {t('viewInContext')}
    </a>
  )
}
