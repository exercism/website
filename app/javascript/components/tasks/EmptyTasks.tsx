import React from 'react'
import { Link } from '@inertiajs/react'
import { EmptyState } from '@/components/forum/common/EmptyState'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { NO_FILTERS, tasksPath } from '@/utils/tasks/urls'
import type { TaskFilters } from './types'
import { TasksIcon } from './icons'

// What the list says when it has no tasks: for one of the viewer's own lists,
// for filters that match nothing, or when there are no tasks at all.
export function EmptyTasks({ filters }: { filters: TaskFilters }) {
  const { t } = useAppTranslation('components/tasks/EmptyTasks.tsx')
  const isFiltered =
    filters.waitingOn || filters.person || filters.repo || filters.track
  const key = isFiltered ? 'filtered' : filters.mine ?? 'all'

  return (
    <EmptyState
      Icon={TasksIcon}
      title={t(`lists.${key}.title`)}
      text={t(`lists.${key}.text`)}
    >
      {isFiltered && (
        <Link
          href={tasksPath({ ...NO_FILTERS, mine: filters.mine })}
          className="btn-default btn-s"
        >
          {t('clearFilters')}
        </Link>
      )}
    </EmptyState>
  )
}
