import React from 'react'
import { useViewer } from '@/hooks/forum/use-viewer'
import { useWatchThread } from '@/hooks/forum/use-watch-thread'
import { goToSignIn } from '@/utils/forum/sign-in'
import { EyeClosedIcon, EyeIcon } from '../icons'
import styles from './WatchToggle.module.css'

// The "Watch this thread" switch beside the thread's title. Its knob is an open
// eye when it is on, and a closed one when off. It sends a signed-out visitor to
// sign in.
export function WatchToggle({
  threadId,
  isWatching,
}: {
  threadId: number
  isWatching: boolean
}) {
  const viewer = useViewer()
  const { busy, toggle } = useWatchThread(threadId, isWatching)

  return (
    <button
      type="button"
      role="switch"
      aria-checked={isWatching}
      className={styles.button}
      disabled={busy}
      onClick={viewer ? toggle : goToSignIn}
    >
      Watch this thread
      <span className={styles.switch} aria-hidden="true">
        <span className={styles.knob}>
          {isWatching ? <EyeIcon /> : <EyeClosedIcon />}
        </span>
      </span>
    </button>
  )
}
