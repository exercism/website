import React from 'react'
import { useJustChanged } from '@/hooks/forum/use-just-changed'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { EyeClosedIcon, EyeIcon } from '../icons'
import { ActionTip } from './ActionTip'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './WatchButton.module.css'

// An eye button that watches something. The eye is open while it is watched, and
// closed when not, and the tooltip says which. A click's
// result shows in words beside it (or below), which fade away. It sends a signed-out visitor to sign in.
export function WatchButton({
  label,
  tip,
  watching,
  noLongerWatching,
  isWatching,
  busy,
  locked = false,
  messageBelow = false,
  onToggle,
}: {
  label: string
  tip: string
  // Such as "Watching thread".
  watching: string
  // What shows after it stops, if it names the thing.
  noLongerWatching?: string
  isWatching: boolean
  busy: boolean
  // Shows the state, and can't be changed here.
  locked?: boolean
  // Shows a click's result under the nearest positioned ancestor.
  messageBelow?: boolean
  onToggle: () => void
}) {
  const { t } = useAppTranslation('components/forum/common/WatchButton.tsx')
  const viewer = useViewer()
  const changed = useJustChanged(isWatching)

  return (
    <span
      className={`${styles.watch} ${messageBelow ? styles.messageBelow : ''}`}
    >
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
      <span role="status">
        {changed && (
          <span key={String(isWatching)} className={styles.message}>
            {isWatching ? watching : noLongerWatching ?? t('noLongerWatching')}
          </span>
        )}
      </span>
    </span>
  )
}
