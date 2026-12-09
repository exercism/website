import React from 'react'
import { Icon } from './Icon'
import { assembleClassNames } from '@/utils/assemble-classnames'
import { useAppTranslation } from '@/i18n/useAppTranslation'
// Rails' ViewComponents::HandleWithFlair reads the same file, so both show the same icon.
import flairIcons from '../../../../config/flairs.json'

export type Flair =
  | 'founder'
  | 'staff'
  | 'top_oss_contributor'
  | 'moderator'
  | 'supermentor'
  | 'lifetime_insider'
  | 'insider'

const FLAIRS: Record<Flair, string> = flairIcons

const FLAIR_SIZE = {
  small: 10,
  base: 13,
  medium: 15,
  large: 17,
  xlarge: 28,
}

export function HandleWithFlair({
  handle,
  flair,
  size = 'base',
  iconClassName,
  className,
}: {
  handle: string
  flair: Flair
  size?: keyof typeof FLAIR_SIZE
  iconClassName?: string
  className?: string
}): JSX.Element | null {
  const { t } = useAppTranslation('components/common/HandleWithFlair.tsx')

  return (
    <span className={assembleClassNames('flex items-center', className)}>
      {handle}
      {Object.prototype.hasOwnProperty.call(FLAIRS, flair) && (
        <>
          &nbsp;
          <Icon
            className={'handle-with-flair-icon ' + iconClassName}
            height={FLAIR_SIZE[size]}
            width={FLAIR_SIZE[size]}
            icon={FLAIRS[flair]}
            title={t(`flair.${flair}`)}
            alt={t('flair.alt', { title: t(`flair.${flair}`) })}
          />
        </>
      )}
    </span>
  )
}
