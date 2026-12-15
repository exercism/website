import React, { useState } from 'react'
import toast from 'react-hot-toast'
import { router } from '@inertiajs/react'
import { WatchButton } from '@/components/forum/common/WatchButton'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { setTaskWatched } from '@/utils/tasks/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { TaskSummary } from './types'

// The eye button that watches a task. A signed-out visitor goes to sign in.
// The sidebar's counts reload, so "You're watching" keeps up.
export function TaskWatchToggle({ task }: { task: TaskSummary }) {
  const { t } = useAppTranslation('components/tasks/TaskWatchToggle.tsx')
  const [isWatching, setIsWatching] = useState(
    task.viewerState?.isWatching ?? false
  )
  const { busy, run } = useForumWrite()
  const name = task.title
  const toggle = () =>
    run(async () => {
      const watching = await setTaskWatched(task.uuid, !isWatching)
      setIsWatching(watching)
      router.reload({ only: ['counts'] })
      toast.success(
        watching ? t('watching', { name }) : t('noLongerWatching', { name })
      )
    }, t('saveFailed'))

  return (
    <WatchButton
      label={t('watch', { name })}
      tip={isWatching ? t('unwatch', { name }) : t('watch', { name })}
      isWatching={isWatching}
      busy={busy}
      onToggle={toggle}
    />
  )
}
