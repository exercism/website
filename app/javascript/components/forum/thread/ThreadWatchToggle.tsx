import React from 'react'
import { useWatchThread } from '@/hooks/forum/use-watch-thread'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { WatchButton } from '../common/WatchButton'

// The eye button that watches the thread, after its title.
export function ThreadWatchToggle({
  threadId,
  isWatching,
}: {
  threadId: number
  isWatching: boolean
}) {
  const { t } = useAppTranslation(
    'components/forum/thread/ThreadWatchToggle.tsx'
  )
  const { busy, toggle } = useWatchThread(threadId, isWatching)

  return (
    <WatchButton
      label={t('watchThisThread')}
      watching={t('watchingThread')}
      tip={isWatching ? t('tipWatching') : t('tipNotWatching')}
      isWatching={isWatching}
      busy={busy}
      onToggle={toggle}
    />
  )
}
