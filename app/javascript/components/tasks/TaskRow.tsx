import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { TrackLabel } from '@/components/forum/common/TrackLabel'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { TaskPerson, TaskSummary } from './types'
import { TaskItemLink } from './TaskItemLink'
import { TaskWatchToggle } from './TaskWatchToggle'
import styles from './TaskRow.module.css'

// A task: its title, its items, who it is waiting on, when something last
// happened and whether that has been looked at yet.
export function TaskRow({ task }: { task: TaskSummary }) {
  const { t } = useAppTranslation('components/tasks/TaskRow.tsx')
  const tracks = uniqueTracks(task)

  return (
    <li className={styles.row} data-task-uuid={task.uuid}>
      <div className={styles.main}>
        <div className={styles.titleLine}>
          <h3 className={styles.title}>{task.title}</h3>
          {task.pendingSince && (
            <span className={styles.outdated}>
              {t('newActivity')} <RelativeTime iso={task.pendingSince} long />
            </span>
          )}
        </div>
        {tracks.length > 0 && (
          <div className={styles.tracks}>
            {tracks.map((track) => (
              <TrackLabel key={track.slug} track={track} />
            ))}
          </div>
        )}
        <ul className={styles.items} aria-label={t('items')}>
          {task.items.map((item) => (
            <li key={`${item.type}-${item.url}`}>
              <TaskItemLink item={item} />
            </li>
          ))}
        </ul>
        {task.contributors.length > 0 && (
          <div className={styles.contributors}>
            {t('contributors', {
              handles: task.contributors.map(({ handle }) => handle).join(', '),
            })}
          </div>
        )}
      </div>
      <div className={styles.waitingOn}>
        <span className={styles.columnLabel}>{t('waitingOn')}</span>
        <People people={task.waitingOn} nobody={t('nobody')} />
      </div>
      <div className={styles.activity}>
        {task.latestActivityAt && (
          <RelativeTime iso={task.latestActivityAt} compact />
        )}
      </div>
      <div className={styles.watch}>
        <TaskWatchToggle task={task} />
      </div>
    </li>
  )
}

function People({ people, nobody }: { people: TaskPerson[]; nobody: string }) {
  if (people.length === 0) {
    return <span className={styles.nobody}>{nobody}</span>
  }
  return (
    <span className={styles.people}>
      {people.map(({ handle, avatarUrl }) => (
        <span key={handle} className={styles.person} title={handle}>
          <Avatar src={avatarUrl} className={styles.avatar} />
          <span className={styles.handle}>{handle}</span>
        </span>
      ))}
    </span>
  )
}

function uniqueTracks(task: TaskSummary) {
  const seen = new Map<string, NonNullable<TaskSummary['items'][0]['track']>>()
  task.items.forEach(({ track }) => {
    if (track && !seen.has(track.slug)) seen.set(track.slug, track)
  })
  return [...seen.values()]
}
