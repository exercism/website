import React, { useState } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { ActionTip } from '../common/ActionTip'
import { FlagIcon } from '../icons'
import { FlagModal } from './FlagModal'
import styles from './PostActions.module.css'

// Reports the post to the moderators, after a modal has asked what is wrong. The
// post is then hidden while a moderator checks it, so that is the only
// confirmation. If the moderator approves it, it comes back with a red flag for
// the user who reported it. A report can't be taken back or repeated.
export function FlagButton({
  post,
  isReported,
}: {
  post: ForumPost
  isReported: boolean
}) {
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
        label={isReported ? 'You flagged this post' : 'Flag for a moderator'}
      >
        <button
          type="button"
          className={`${styles.action} ${styles.iconOnly} ${styles.flag} ${
            isReported ? styles.flagged : ''
          }`}
          aria-label="Flag for a moderator"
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
          onFlagged={() => threadPage.postReported(post)}
          onClose={() => setAsking(false)}
        />
      )}
    </>
  )
}
