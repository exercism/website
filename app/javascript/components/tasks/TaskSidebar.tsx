import React from 'react'
import { router } from '@inertiajs/react'
import { ForumSelect } from '@/components/forum/common/ForumSelect'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import fields from '@/components/forum/common/Fields.module.css'
import { EyeIcon } from '@/components/forum/icons'
import { useViewer } from '@/hooks/forum/use-viewer'
import { signInPath } from '@/utils/forum/sign-in'
import { tasksPath } from '@/utils/tasks/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { MineList, TaskChoices, TaskCounts, TaskFilters } from './types'
import { HourglassIcon, PeopleIcon, TasksIcon } from './icons'
import { TaskListCard } from './TaskListCard'
import styles from './TaskSidebar.module.css'

const LISTS: { list: MineList; Icon: typeof TasksIcon }[] = [
  { list: 'waiting_on', Icon: HourglassIcon },
  { list: 'contributed', Icon: PeopleIcon },
  { list: 'watching', Icon: EyeIcon },
]

const COUNT_KEYS: Record<MineList, keyof TaskCounts> = {
  waiting_on: 'waitingOn',
  contributed: 'contributed',
  watching: 'watching',
}

// The lists on the left of the tasks: every task and the viewer's own
// lists, then the filters. Choosing a list keeps the filters, and choosing a
// filter keeps the list. Either goes back to the first page.
export function TaskSidebar({
  filters,
  counts,
  choices,
}: {
  filters: TaskFilters
  counts: TaskCounts | null
  choices: TaskChoices
}) {
  const { t } = useAppTranslation('components/tasks/TaskSidebar.tsx')
  const viewer = useViewer()
  const visit = (changed: Partial<TaskFilters>) =>
    router.visit(tasksPath({ ...filters, ...changed }), {
      preserveScroll: true,
    })
  const people = [
    { value: '', label: t('anyone') },
    ...choices.people.map(({ handle }) => ({ value: handle, label: handle })),
  ]

  return (
    <nav aria-label={t('listsLabel')} className={styles.sidebar}>
      <div className={styles.cards}>
        <TaskListCard
          href={tasksPath({ ...filters, mine: null })}
          name={t('lists.all.name')}
          description={t('lists.all.description')}
          Icon={TasksIcon}
          count={counts?.all}
          current={filters.mine === null}
        />
        {LISTS.map(({ list, Icon }) => {
          const href = tasksPath({ ...filters, mine: list })
          return (
            <TaskListCard
              key={list}
              href={viewer ? href : signInPath(href)}
              isExternal={!viewer}
              name={t(`lists.${list}.name`)}
              description={t(`lists.${list}.description`)}
              Icon={Icon}
              count={counts?.[COUNT_KEYS[list]]}
              current={filters.mine === list}
            />
          )
        })}
      </div>

      <div className={`${styles.filters} ${fields.compact}`}>
        <h2 className={styles.filtersHeading}>{t('filter')}</h2>
        <div className={styles.field}>
          <span className={styles.label}>{t('repo')}</span>
          <ForumSelect<string>
            ariaLabel={t('repo')}
            choices={[
              { value: '', label: t('anyRepo') },
              ...choices.repos.map((repo) => ({ value: repo, label: repo })),
            ]}
            value={filters.repo ?? ''}
            onChange={(repo) => visit({ repo: repo || null })}
          />
        </div>
        <div className={styles.field}>
          <span className={styles.label}>{t('track')}</span>
          <TrackPicker
            ariaLabel={t('track')}
            anyLabel={t('anyTrack')}
            tracks={choices.tracks}
            value={filters.track}
            onChange={(track) => visit({ track })}
          />
        </div>
        <div className={styles.field}>
          <span className={styles.label}>{t('waitingOn')}</span>
          <ForumSelect<string>
            ariaLabel={t('waitingOn')}
            choices={people}
            value={filters.waitingOn ?? ''}
            onChange={(handle) => visit({ waitingOn: handle || null })}
          />
        </div>
        <div className={styles.field}>
          <span className={styles.label}>{t('person')}</span>
          <ForumSelect<string>
            ariaLabel={t('person')}
            choices={people}
            value={filters.person ?? ''}
            onChange={(handle) => visit({ person: handle || null })}
          />
        </div>
      </div>
    </nav>
  )
}
