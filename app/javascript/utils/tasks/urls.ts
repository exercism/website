import type { TaskFilters } from '@/components/tasks/types'
import { localePrefix } from '@/utils/forum/urls'

export const NO_FILTERS: TaskFilters = {
  mine: null,
  waitingOn: null,
  person: null,
  repo: null,
  track: null,
}

// The Tasks page with the filters and the page, such as
// /contributing/tasks?mine=waiting_on&repo=exercism%2Fruby
export function tasksPath(filters: TaskFilters, page?: number): string {
  const query = new URLSearchParams()
  if (filters.mine) query.set('mine', filters.mine)
  if (filters.waitingOn) query.set('waiting_on', filters.waitingOn)
  if (filters.person) query.set('person', filters.person)
  if (filters.repo) query.set('repo', filters.repo)
  if (filters.track) query.set('track', filters.track)
  if (page && page > 1) query.set('page', String(page))

  const search = query.toString()
  return `${localePrefix()}/contributing/tasks${search ? `?${search}` : ''}`
}
