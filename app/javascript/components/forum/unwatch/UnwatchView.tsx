import React from 'react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
import type { ForumUnwatch, UnwatchesShowProps } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import {
  unwatchCategoryWithToken,
  unwatchThreadWithToken,
} from '@/utils/forum/api'
import { threadPath } from '@/utils/forum/urls'
import { PageHeading } from '../search/PageHeading'
import styles from './UnwatchView.module.css'

type Props = Pick<UnwatchesShowProps, 'unwatch' | 'copy' | 'preferencesUrl'>

// Mutes the thread, and stops watching the category if the email came from
// one. Each button sends the email's token to its own resource's unwatch
// endpoint, then the page reloads what it shows.
export function UnwatchView({ unwatch, copy, preferencesUrl }: Props) {
  return (
    <div className={styles.page}>
      <PageHeading title={copy.heading} />
      {unwatch ? (
        <Choices unwatch={unwatch} copy={copy} />
      ) : (
        <p className={styles.text}>{copy.invalidLink}</p>
      )}
      <section className={styles.section}>
        {unwatch && <h2 className={styles.title}>{copy.allEmailsTitle}</h2>}
        {unwatch && <p className={styles.text}>{copy.allEmailsText}</p>}
        <a href={preferencesUrl} className="btn-default btn-m">
          {copy.manageEmails}
        </a>
      </section>
    </div>
  )
}

function Choices({
  unwatch,
  copy,
}: {
  unwatch: ForumUnwatch
  copy: UnwatchesShowProps['copy']
}) {
  const { busy, run } = useForumWrite()
  const { token, thread, category } = unwatch

  const change = (write: () => Promise<void>) =>
    run(async () => {
      await write()
      toast.success(copy.done)
      router.reload({ only: ['unwatch'] })
    }, copy.failed)

  return (
    <>
      <section className={styles.section}>
        <h2 className={styles.title}>
          <a href={threadPath(thread)}>{thread.title}</a>
        </h2>
        {unwatch.isEmailedAboutThread ? (
          <>
            <p className={styles.text}>
              {unwatch.isWatchingThread || !category
                ? copy.watchingThread
                : copy.watchingThroughCategory}
            </p>
            <button
              type="button"
              className="btn-primary btn-m"
              disabled={busy}
              onClick={() =>
                change(() => unwatchThreadWithToken(thread.id, token))
              }
            >
              {copy.stopThreadEmails}
            </button>
          </>
        ) : (
          <p className={styles.text}>{copy.notEmailedAboutThread}</p>
        )}
      </section>

      {category && unwatch.isWatchingCategory && (
        <section className={styles.section}>
          <h2 className={styles.title}>{category.name}</h2>
          <p className={styles.text}>{copy.watchingCategory}</p>
          <button
            type="button"
            className="btn-default btn-m"
            disabled={busy}
            onClick={() =>
              change(() => unwatchCategoryWithToken(category.id, token))
            }
          >
            {copy.stopWatchingCategory}
          </button>
        </section>
      )}
    </>
  )
}
