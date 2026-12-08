import React from 'react'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { EyeClosedIcon, EyeIcon } from '../icons'
import styles from './WatchSwitch.module.css'

// A "Watch ..." switch, for a thread or a category. Its knob is an open eye
// when it is on, and a closed one when off. It sends a signed-out visitor to
// sign in.
export function WatchSwitch({
  label,
  isWatching,
  busy,
  onToggle,
  className,
}: {
  label: string
  isWatching: boolean
  busy: boolean
  onToggle: () => void
  className?: string
}) {
  const viewer = useViewer()

  return (
    <button
      type="button"
      role="switch"
      aria-checked={isWatching}
      className={`${styles.button} ${className ?? ''}`}
      disabled={busy}
      onClick={viewer ? onToggle : goToSignIn}
    >
      {label}
      <span className={styles.switch} aria-hidden="true">
        <span className={styles.knob}>
          {isWatching ? <EyeIcon /> : <EyeClosedIcon />}
        </span>
      </span>
    </button>
  )
}
