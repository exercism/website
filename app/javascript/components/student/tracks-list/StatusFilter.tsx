// i18n-key-prefix: statusFilter
// i18n-namespace: components/student/tracks-list
import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export type TrackStatus = 'all' | 'in_progress' | 'not_started'

const STATUSES: readonly TrackStatus[] = ['all', 'in_progress', 'not_started']

// Tabs that show all tracks, the ones the student has joined, or the rest,
// in the style of the forum's tabs.
export function StatusFilter({
  value,
  setValue,
}: {
  value: TrackStatus
  setValue: (status: TrackStatus) => void
}): JSX.Element {
  const { t } = useAppTranslation('components/student/tracks-list')
  const labels: Record<TrackStatus, string> = {
    all: t('statusFilter.all'),
    in_progress: t('statusFilter.inProgress'),
    not_started: t('statusFilter.notStarted'),
  }

  return (
    <div
      className="--status-filter"
      role="group"
      aria-label={t('statusFilter.label')}
    >
      {STATUSES.map((status) => (
        <button
          key={status}
          type="button"
          aria-pressed={value === status}
          onClick={() => setValue(status)}
        >
          {labels[status]}
        </button>
      ))}
    </div>
  )
}
