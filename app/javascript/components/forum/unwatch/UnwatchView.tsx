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
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PageHeading } from '../search/PageHeading'
import styles from './UnwatchView.module.css'

type Props = Pick<UnwatchesShowProps, 'unwatch' | 'preferencesUrl'>

// Mutes the thread, and stops watching the category if the email came from
// one. Each button sends the email's token to its own resource's unwatch
// endpoint, then the page reloads what it shows.
export function UnwatchView({ unwatch, preferencesUrl }: Props) {
  const { t } = useAppTranslation('components/forum/unwatch/UnwatchView.tsx')

  return (
    <div className={styles.page}>
      <PageHeading title={t('heading')} />
      {unwatch ? (
        <Choices unwatch={unwatch} />
      ) : (
        <p className={styles.text}>{t('invalidLink')}</p>
      )}
      <section className={styles.section}>
        {unwatch && <h2 className={styles.title}>{t('allEmailsTitle')}</h2>}
        {unwatch && <p className={styles.text}>{t('allEmailsText')}</p>}
        <a href={preferencesUrl} className="btn-default btn-m">
          {t('manageEmails')}
        </a>
      </section>
    </div>
  )
}

function Choices({ unwatch }: { unwatch: ForumUnwatch }) {
  const { t } = useAppTranslation('components/forum/unwatch/UnwatchView.tsx')
  const { busy, run } = useForumWrite()
  const { token, thread, category } = unwatch

  const change = (write: () => Promise<void>) =>
    run(async () => {
      await write()
      toast.success(t('done'))
      router.reload({ only: ['unwatch'] })
    }, t('failed'))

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
                ? t('watchingThread')
                : t('watchingThroughCategory', { categoryName: category.name })}
            </p>
            <button
              type="button"
              className="btn-primary btn-m"
              disabled={busy}
              onClick={() =>
                change(() => unwatchThreadWithToken(thread.id, token))
              }
            >
              {t('stopThreadEmails')}
            </button>
          </>
        ) : (
          <p className={styles.text}>{t('notEmailedAboutThread')}</p>
        )}
      </section>

      {category && unwatch.isWatchingCategory && (
        <section className={styles.section}>
          <h2 className={styles.title}>{category.name}</h2>
          <p className={styles.text}>
            {t('watchingCategory', { categoryName: category.name })}
          </p>
          <button
            type="button"
            className="btn-default btn-m"
            disabled={busy}
            onClick={() =>
              change(() => unwatchCategoryWithToken(category.id, token))
            }
          >
            {t('stopWatchingCategory', { categoryName: category.name })}
          </button>
        </section>
      )}
    </>
  )
}
