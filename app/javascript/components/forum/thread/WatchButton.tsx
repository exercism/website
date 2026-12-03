import React, { useState } from 'react'
import toast from 'react-hot-toast'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { unwatchThread, watchThread } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import styles from './WatchButton.module.css'

const WATCHING_HINT = "You'll be told about new replies. Click to stop."
const NOT_WATCHING_HINT = "You won't be told about new replies."

/**
 * Watches the thread, or mutes it. Replying in a thread watches it, unless the
 * user muted it. Nothing reads the watch yet, so there are no notifications.
 */
export function WatchButton({
  threadId,
  isWatching,
}: {
  threadId: number
  isWatching: boolean
}) {
  const threadPage = useThreadPageUpdates()
  const [busy, setBusy] = useState(false)

  const toggle = async () => {
    if (busy) {
      return
    }
    setBusy(true)
    try {
      const watching = isWatching
        ? await unwatchThread(threadId)
        : await watchThread(threadId)
      threadPage.watchChanged(threadId, watching)
    } catch (error) {
      reportError(error)
      toast.error("We couldn't change that. Please try again.")
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className={styles.watch}>
      <button
        type="button"
        className={`${styles.button} ${isWatching ? styles.on : ''}`}
        aria-pressed={isWatching}
        disabled={busy}
        onClick={toggle}
      >
        <svg
          width="16"
          height="16"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          aria-hidden="true"
        >
          <path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z" />
          <circle cx="12" cy="12" r="3" />
        </svg>
        {isWatching ? 'Watching' : 'Watch this thread'}
      </button>
      <p className={styles.hint}>
        {isWatching ? WATCHING_HINT : NOT_WATCHING_HINT}
      </p>
    </div>
  )
}
