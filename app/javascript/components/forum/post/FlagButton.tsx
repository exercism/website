import React, { useState } from 'react'
import toast from 'react-hot-toast'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { FlagIcon } from '../icons'
import styles from './PostActions.module.css'

// TODO: DO NOT MERGE until this works ("Before we merge" in
// docs/context/forum.md). It only changes how the button looks, so no moderator
// hears about it. The designed messages are "Thanks. A moderator will take a
// look." and "Flag removed."
export function FlagButton() {
  const viewer = useViewer()
  const [flagged, setFlagged] = useState(false)

  const toggle = () => {
    if (!viewer) {
      goToSignIn()
      return
    }
    setFlagged(!flagged)
    toast("Flagging isn't built yet, so nothing was sent.")
  }

  return (
    <button
      type="button"
      className={`${styles.action} ${styles.flag} ${
        flagged ? `${styles.flagged} ${styles.justFlagged}` : ''
      }`}
      title="Flag this post for a moderator"
      aria-pressed={flagged}
      onClick={toggle}
    >
      <FlagIcon className={styles.icon} />
      {flagged ? 'Flagged' : 'Flag'}
    </button>
  )
}
