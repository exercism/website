import React from 'react'
import { Icon } from '@/components/common/Icon'
import {
  FlairHoverCard,
  FlairIcon,
  isKnownFlair,
} from '@/components/common/FlairChip'
import type { Flair } from '@/components/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { pageLocale } from '@/utils/page-locale'
import { ReputationHoverCard } from './UserReputation'
import styles from './UserCredentials.module.css'

export type UserCredentialsProps = {
  reputation: number
  // Every flair the user has, in the order to show them.
  flairs: readonly Flair[]
}

// A user's reputation and flairs in one chip, as shown beside their name.
export function UserCredentials({
  reputation,
  flairs,
}: UserCredentialsProps): JSX.Element {
  const { t } = useAppTranslation(
    'components/user-identity/UserCredentials.tsx'
  )
  const value = formatReputation(reputation)
  const knownFlairs = flairs.filter(isKnownFlair)

  return (
    <span className={styles.credentials}>
      <ReputationHoverCard value={value}>
        <span className={styles.reputation} tabIndex={0}>
          <Icon icon="reputation-gold" alt={t('reputation')} />
          {value}
        </span>
      </ReputationHoverCard>
      {knownFlairs.length > 0 && (
        <i className={styles.divider} aria-hidden="true" />
      )}
      {knownFlairs.map((flair) => (
        <FlairHoverCard key={flair} flair={flair}>
          <span className={styles.flair} tabIndex={0}>
            <FlairIcon flair={flair} />
          </span>
        </FlairHoverCard>
      ))}
    </span>
  )
}

// 9800 -> "9.8k" in English, "9,8 k" in French and "9800" in German, whose
// short forms start at a million. Intl writes English thousands as "K", and
// the site writes them as "k" (see User::FormatReputation).
export function formatReputation(reputation: number): string {
  return new Intl.NumberFormat(pageLocale(), { notation: 'compact' })
    .formatToParts(reputation)
    .map((part) =>
      part.type === 'compact' && part.value === 'K' ? 'k' : part.value
    )
    .join('')
}

export default UserCredentials
