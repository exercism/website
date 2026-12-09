import React from 'react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
import type { ForumUnwatch } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import {
  unwatchCategoryWithToken,
  unwatchThreadWithToken,
} from '@/utils/forum/api'
import { threadPath } from '@/utils/forum/urls'
import { PageHeading } from '../search/PageHeading'
import styles from './UnwatchView.module.css'

const FAILED = "We couldn't change that. Please try again."

// Mutes the thread, and stops watching the category if the email came from
// one. Each button sends the email's token to its own resource's unwatch
// endpoint, then the page reloads what it shows.
export function UnwatchView({ unwatch }: { unwatch: ForumUnwatch | null }) {
  const { busy, run } = useForumWrite()

  if (!unwatch) {
    return (
      <div className={styles.page}>
        <PageHeading title="Forum emails" />
        <p className={styles.text}>
          {"This link isn't valid. You can manage your forum emails on your "}
          <a href="/settings/communication_preferences">
            communication preferences
          </a>{' '}
          page.
        </p>
      </div>
    )
  }

  const { token, thread, category } = unwatch

  const change = (write: () => Promise<void>) =>
    run(async () => {
      await write()
      toast.success("Done. You won't get emails about it any more.")
      router.reload({ only: ['unwatch'] })
    }, FAILED)

  return (
    <div className={styles.page}>
      <PageHeading title="Forum emails" />

      <section className={styles.section}>
        <h2 className={styles.title}>
          <a href={threadPath(thread)}>{thread.title}</a>
        </h2>
        {unwatch.isEmailedAboutThread ? (
          <>
            <p className={styles.text}>
              {unwatch.isWatchingThread || !category
                ? "You're watching this thread, so we email you when someone replies."
                : `We email you about this thread because you watch ${category.name}.`}
            </p>
            <button
              type="button"
              className="btn-primary btn-m"
              disabled={busy}
              onClick={() =>
                change(() => unwatchThreadWithToken(thread.id, token))
              }
            >
              Stop emails about this thread
            </button>
          </>
        ) : (
          <p className={styles.text}>
            {"You won't get emails about this thread."}
          </p>
        )}
      </section>

      {category && unwatch.isWatchingCategory && (
        <section className={styles.section}>
          <h2 className={styles.title}>{category.name}</h2>
          <p className={styles.text}>
            {`You're watching ${category.name}, so we email you about every new post in it.`}
          </p>
          <button
            type="button"
            className="btn-default btn-m"
            disabled={busy}
            onClick={() =>
              change(() => unwatchCategoryWithToken(category.id, token))
            }
          >
            Stop watching {category.name}
          </button>
        </section>
      )}

      <section className={styles.section}>
        <h2 className={styles.title}>All forum emails</h2>
        <p className={styles.text}>
          To stop every email about the forum, turn off forum emails on the{' '}
          <a href={unwatch.preferencesUrl}>communication preferences</a> page.
        </p>
      </section>
    </div>
  )
}
