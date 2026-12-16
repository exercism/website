import React from 'react'
import { MessagesIcon } from '@/components/forum/icons'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { TaskItem } from './types'
import {
  ClosedIssueIcon,
  IssueIcon,
  MergedIcon,
  PullRequestIcon,
} from './icons'
import styles from './TaskItemLink.module.css'

// One of a task's issues, pull requests or forum threads, with an icon for
// what it is and its state, like GitHub's. GitHub opens in a new tab.
export function TaskItemLink({ item }: { item: TaskItem }) {
  const { t } = useAppTranslation('components/tasks/TaskItemLink.tsx')
  const isGithub = item.type !== 'forum_thread'
  const Icon = iconFor(item)

  return (
    <a
      href={item.url}
      className={`${styles.item} ${styles[item.state ?? 'thread']}`}
      title={item.title}
      {...(isGithub ? { target: '_blank', rel: 'noreferrer' } : {})}
    >
      <Icon className={styles.icon} />
      <span className="sr-only">
        {t(`kinds.${item.type}.${item.state ?? 'any'}`)}
      </span>
      <span className={styles.where}>
        {isGithub ? `${item.repo}#${item.number}` : item.category}
      </span>
      <span className={styles.title}>{item.title}</span>
      {item.isPending && (
        <span className={styles.pending} title={t('pending')}>
          <span className="sr-only">{t('pending')}</span>
        </span>
      )}
    </a>
  )
}

function iconFor(item: TaskItem) {
  if (item.type === 'forum_thread') return MessagesIcon
  if (item.type === 'github_issue') {
    return item.state === 'closed' ? ClosedIssueIcon : IssueIcon
  }
  return item.state === 'merged' ? MergedIcon : PullRequestIcon
}
