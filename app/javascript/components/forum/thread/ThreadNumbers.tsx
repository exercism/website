import React from 'react'
import type { ThreadsShowProps } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ThreadNumbers.module.css'

// The thread's posts, views, likes and watchers, above "Thread at a glance".
export function ThreadNumbers({ thread }: Pick<ThreadsShowProps, 'thread'>) {
  const { t } = useAppTranslation('components/forum/thread/ThreadNumbers.tsx')

  return (
    <dl className={styles.numbers}>
      <Figure
        value={thread.postsCount}
        label={t('posts', { count: thread.postsCount })}
      />
      <Figure
        value={thread.viewsCount}
        label={t('views', { count: thread.viewsCount })}
      />
      <Figure
        value={thread.likesCount}
        label={t('likes', { count: thread.likesCount })}
      />
      <Figure
        value={thread.watchersCount}
        label={t('watching', { count: thread.watchersCount })}
      />
    </dl>
  )
}

function Figure({ value, label }: { value: number; label: string }) {
  return (
    <div>
      <dt>{label}</dt>
      <dd>{formatCount(value)}</dd>
    </div>
  )
}
