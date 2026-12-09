import React, { useState } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ActionTip } from '../common/ActionTip'
import { FlagIcon } from '../icons'
import { FlagModal } from './FlagModal'
import styles from './PostActions.module.css'

// Reports the post to the moderators, after a modal has asked what is wrong.
// The flag turns red, and the post shows as moderation now has it: pending
// moderation if the report flagged it or put its author in purgatory, and as it
// was if its author is trusted. A report can't be taken back or repeated.
export function FlagButton({
  post,
  isReported,
}: {
  post: ForumPost
  isReported: boolean
}) {
  const { t } = useAppTranslation('components/forum/post/FlagButton.tsx')
  const viewer = useViewer()
  const threadPage = useThreadPageUpdates()
  const [asking, setAsking] = useState(false)

  const handleClick = () => {
    if (!viewer) {
      goToSignIn()
    } else if (!isReported) {
      setAsking(true)
    }
  }

  return (
    <>
      <ActionTip
        label={isReported ? t('youFlaggedThisPost') : t('flagForAModerator')}
      >
        <button
          type="button"
          className={`${styles.action} ${styles.iconOnly} ${styles.flag} ${
            isReported ? styles.flagged : ''
          }`}
          aria-label={t('flagForAModerator')}
          aria-pressed={isReported}
          aria-disabled={isReported || undefined}
          onClick={handleClick}
        >
          <FlagIcon className={styles.icon} />
        </button>
      </ActionTip>
      {asking && (
        <FlagModal
          post={post}
          onFlagged={(reported) => threadPage.postReported(reported)}
          onClose={() => setAsking(false)}
        />
      )}
    </>
  )
}
