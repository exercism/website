import React from 'react'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { EyeClosedIcon, EyeIcon } from '../icons'
import { ActionTip } from './ActionTip'
import styles from './WatchButton.module.css'

// An eye button that watches something. The eye is open while it is watched, and
// closed when not. It sends a signed-out visitor to sign in.
export function WatchButton({
  label,
  tip,
  isWatching,
  busy,
  locked = false,
  onToggle,
}: {
  label: string
  tip: string
  isWatching: boolean
  busy: boolean
  // Shows the state, and can't be changed here.
  locked?: boolean
  onToggle: () => void
}) {
  const viewer = useViewer()

  return (
    <span className={styles.watch}>
      <ActionTip label={tip}>
        <button
          type="button"
          aria-pressed={isWatching}
          aria-label={label}
          // A disabled button has no tooltip, so a locked one stays enabled.
          aria-disabled={locked || undefined}
          className={styles.button}
          disabled={busy}
          onClick={locked ? undefined : viewer ? onToggle : goToSignIn}
        >
          {isWatching ? <EyeIcon /> : <EyeClosedIcon />}
        </button>
      </ActionTip>
    </span>
  )
}
