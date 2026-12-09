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

// Flairs missing from this list have their own rarity line in the locale file.
const RARITY_PERCENTAGE: Partial<Record<Flair, string>> = {
  top_oss_contributor: '0.01',
  supermentor: '0.02',
  lifetime_insider: '0.02',
  insider: '0.05',
}

export function FlairChip({ flair }: { flair: Flair }): JSX.Element | null {
  const { t } = useAppTranslation('components/common/FlairChip.tsx')
  if (!(flair in FLAIR_ICONS)) return null

  return (
    <HoverCard
      {...CARDS[flair]}
      title={t(`flairs.${flair}.title`)}
      subtitle={
        flair in RARITY_PERCENTAGE
          ? t('rarity', { percentage: RARITY_PERCENTAGE[flair] })
          : t(`flairs.${flair}.rarity`)
      }
      description={t(`flairs.${flair}.description`)}
      fact={t(`flairs.${flair}.fact`)}
    >
      <span className={`c-flair-chip --${flair}`} tabIndex={0}>
        <Icon icon={FLAIR_ICONS[flair]} alt={t(`flairs.${flair}.title`)} />
      </span>
    </HoverCard>
  )
}

export default FlairChip
