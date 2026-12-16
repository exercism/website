import React from 'react'
import { Pagination } from '@/components/forum/common/Pagination'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { EmptyTasks } from '@/components/tasks/EmptyTasks'
import { TaskList } from '@/components/tasks/TaskList'
import { TaskSidebar } from '@/components/tasks/TaskSidebar'
import { TasksLayout } from '@/components/tasks/TasksLayout'
import type { TasksIndexProps } from '@/components/tasks/types'
import { PageHead } from '@/inertia/PageHead'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { tasksPath } from '@/utils/tasks/urls'
import styles from './Index.module.css'

// The props that differ between the page's lists, filters and pages.
const LIST_PROPS = ['tasks', 'counts', 'filters', 'choices']

export default function Index({
  tasks,
  counts,
  filters,
  choices,
  meta,
}: TasksIndexProps) {
  const { t } = useAppTranslation('pages/Contributing/Tasks/Index.tsx')

  return (
    <>
      <PageHead meta={meta} />
      <ForumColumns
        side="start"
        sidebar={
          <TaskSidebar filters={filters} counts={counts} choices={choices} />
        }
      >
        <div className={styles.top}>
          <h1 className={styles.heading}>
            {t(`headings.${filters.mine ?? 'all'}`)}
          </h1>
          <p className={styles.intro}>{t('intro')}</p>
        </div>
        <section className={styles.panel}>
          {tasks.results.length > 0 ? (
            <TaskList tasks={tasks.results} />
          ) : (
            <EmptyTasks filters={filters} />
          )}
        </section>
        <Pagination
          meta={tasks.meta}
          hrefFor={(page) => tasksPath(filters, page)}
          only={LIST_PROPS}
        />
      </ForumColumns>
    </>
  )
}

Index.layout = TasksLayout
