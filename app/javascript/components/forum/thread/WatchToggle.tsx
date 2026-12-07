import React from 'react'
import { useWatchThread } from '@/hooks/forum/use-watch-thread'
import { WatchSwitch } from '../common/WatchSwitch'

// The "Watch this thread" switch beside the thread's title.
export function WatchToggle({
  threadId,
  isWatching,
}: {
  threadId: number
  isWatching: boolean
}) {
  const { busy, toggle } = useWatchThread(threadId, isWatching)

  return (
    <WatchSwitch
      label="Watch this thread"
      isWatching={isWatching}
      busy={busy}
      onToggle={toggle}
    />
  )
}
