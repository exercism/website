import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { TaskSummary } from './types'
import { TaskRow } from './TaskRow'
import styles from './TaskList.module.css'

export function TaskList({ tasks }: { tasks: TaskSummary[] }) {
  const { t } = useAppTranslation('components/tasks/TaskList.tsx')

  return (
    <div className={styles.table}>
      {/* Each row says what its columns are to a screen reader. */}
      <div className={styles.head} aria-hidden="true">
        <span>{t('task')}</span>
        <span>{t('waitingOn')}</span>
        <span className={styles.numeric}>{t('activity')}</span>
        <span />
      </div>
      <ul aria-label={t('tasks')}>
        {tasks.map((task) => (
          <TaskRow key={task.uuid} task={task} />
        ))}
      </ul>
    </div>
  )
}
