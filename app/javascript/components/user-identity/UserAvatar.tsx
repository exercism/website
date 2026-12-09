import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { Icon } from '@/components/common/Icon'
import type { Flair } from '@/components/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { useUserIdentity, profilePath } from './useUserIdentity'
// Rails' avatar helpers read the same file, so both show the same icon.
import flairIcons from '../../../../config/flairs.json'

const FLAIR_ICONS: Record<Flair, string> = flairIcons

export type UserAvatarProps = {
  handle: string
  /** Wrap the avatar in a link to the user's profile, if they have one */
  link?: boolean
  className?: string
}

export function UserAvatar({
  handle,
  link = false,
  className,
}: UserAvatarProps): JSX.Element {
  const { data } = useUserIdentity(handle)

  // Reserve the layout space before the URL arrives
  if (!data) {
    return <div className={`c-avatar ${className || ''}`} />
  }

  const avatar = (
    <AvatarWithFlair
      src={data.avatarUrl}
      handle={handle}
      flair={data.flair}
      className={className}
    />
  )

  if (!link || !data.hasProfile) return avatar

  return <a href={profilePath(handle)}>{avatar}</a>
}

// An avatar with the user's flair in a small circle on its edge. Use it when
// the page already has the user's avatar and flair, to skip UserAvatar's fetch.
export function AvatarWithFlair({
  src,
  handle,
  flair,
  className,
}: {
  src: string
  handle?: string
  flair: Flair | null | undefined
  className?: string
}): JSX.Element {
  const hasFlair = !!flair && flair in FLAIR_ICONS

  return (
    <Avatar
      src={src}
      handle={handle}
      className={`${className || ''}${hasFlair ? ' has-avatar-flair' : ''}`}
    >
      {hasFlair ? <AvatarFlair flair={flair as Flair} /> : null}
    </Avatar>
  )
}

function AvatarFlair({ flair }: { flair: Flair }): JSX.Element {
  const { t } = useAppTranslation('components/user-identity/UserAvatar.tsx')
  const title = t(`flair.${flair}`)

  return (
    <span className="c-avatar-flair">
      <Icon
        icon={FLAIR_ICONS[flair]}
        title={title}
        alt={t('flair.alt', { title })}
      />
    </span>
  )
}

export default UserAvatar
