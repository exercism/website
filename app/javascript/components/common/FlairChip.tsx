import React from 'react'
import { Icon } from '@/components/common/Icon'
import { HoverCard, type HoverCardDetails } from '@/components/common/HoverCard'
import type { Flair } from '@/components/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
// Rails' avatar helpers and UserAvatar read the same file, so all show the same icon.
import flairIcons from '../../../../config/flairs.json'

const FLAIR_ICONS: Record<Flair, string> = flairIcons

const CARDS: Record<
  Flair,
  Pick<HoverCardDetails, 'icon' | 'tint' | 'animation' | 'confetti'>
> = {
  founder: {
    icon: 'flair-card-staff',
    tint: 'linear-gradient(135deg, #F6F4FE, #F8F8FA)',
    animation: 'wiggle',
  },
  staff: {
    icon: 'flair-card-staff',
    tint: 'linear-gradient(135deg, #F6F4FE, #F8F8FA)',
    animation: 'wiggle',
  },
  top_oss_contributor: {
    icon: 'flair-card-top-oss-contributor',
    tint: '#F3F7FE',
    animation: 'peek',
  },
  supermentor: {
    icon: 'flair-card-supermentor',
    tint: '#FFF9E8',
    animation: 'sweep-up',
  },
  moderator: {
    icon: 'flair-card-moderator',
    tint: '#FFF3F0',
    animation: 'flip',
  },
  lifetime_insider: {
    icon: 'flair-card-lifetime-insider',
    tint: 'linear-gradient(135deg, #FFF0F7, #FFF8E2, #EEFBF6, #F3F0FF)',
    animation: 'gem-pulse',
    confetti: true,
  },
  insider: {
    icon: 'flair-card-insider',
    tint: '#F5F3FD',
    animation: 'gem-pulse',
  },
}

export function isKnownFlair(flair: string): flair is Flair {
  return flair in FLAIR_ICONS
}

export function FlairChip({ flair }: { flair: Flair }): JSX.Element | null {
  if (!isKnownFlair(flair)) return null

  return (
    <FlairHoverCard flair={flair}>
      <span className={`c-flair-chip --${flair}`} tabIndex={0}>
        <FlairIcon flair={flair} />
      </span>
    </FlairHoverCard>
  )
}

// The card that explains a flair. The child must be focusable, so that the
// card also opens from the keyboard.
export function FlairHoverCard({
  flair,
  children,
}: {
  flair: Flair
  children: React.ReactElement
}): JSX.Element {
  const { t } = useAppTranslation('components/common/FlairChip.tsx')

  return (
    <HoverCard
      {...CARDS[flair]}
      title={t(`flairs.${flair}.title`)}
      subtitle={t(`flairs.${flair}.rarity`)}
      description={t(`flairs.${flair}.description`)}
    >
      {children}
    </HoverCard>
  )
}

export function FlairIcon({ flair }: { flair: Flair }): JSX.Element {
  const { t } = useAppTranslation('components/common/FlairChip.tsx')

  return <Icon icon={FLAIR_ICONS[flair]} alt={t(`flairs.${flair}.title`)} />
}

export default FlairChip
