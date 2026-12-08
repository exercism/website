import React from 'react'
import { useWatchThread } from '@/hooks/forum/use-watch-thread'
import { WatchButton } from '../common/WatchButton'

// The eye button that watches the thread, after its title.
export function ThreadWatchToggle({
  threadId,
  isWatching,
}: {
  threadId: number
  isWatching: boolean
}) {
  const { busy, toggle } = useWatchThread(threadId, isWatching)

  return (
    <WatchButton
      label="Watch this thread"
      watching="Watching thread"
      tip={
        isWatching
          ? 'You are watching this thread. Click to unwatch.'
          : "You aren't watching this thread. Click to watch."
      }
      isWatching={isWatching}
      busy={busy}
      onToggle={toggle}
    />
  )
}
