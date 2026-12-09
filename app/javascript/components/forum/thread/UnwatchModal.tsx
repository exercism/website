import React, { useEffect, useState } from 'react'
import { router } from '@inertiajs/react'
import toast from 'react-hot-toast'
import type { ThreadUnwatch } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { useViewer } from '@/hooks/forum/use-viewer'
import {
  unwatchCategoryWithToken,
  unwatchThreadWithToken,
} from '@/utils/forum/api'
import { useHydrated } from '@/inertia/useHydrated'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PostDialog } from '../common/PostDialog'
import { EyeClosedIcon } from '../icons'
import styles from './UnwatchModal.module.css'

// Opens when the reader follows the Unwatch link in a forum email. Opening the
// link changes nothing, so a mail scanner that follows it unwatches nobody.
// The reader confirms here, and the token from the link says who they are, so
// it works without signing in. Once the modal closes, the token leaves the URL,
// so a reload doesn't open it again.
export function UnwatchModal({
  threadId,
  unwatch,
}: {
  threadId: number
  unwatch: ThreadUnwatch
}) {
  const { t } = useAppTranslation('components/forum/thread/UnwatchModal.tsx')
  const hydrated = useHydrated()
  const viewer = useViewer()
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()
  const [alsoCategory, setAlsoCategory] = useState(false)

  useEffect(() => {
    if (!unwatch.isValid) {
      toast.error(t('invalidLink'))
      forgetUnwatch()
    }
  }, [unwatch.isValid, t])

  if (!unwatch.isValid) {
    return null
  }
  const { token, category } = unwatch

  const confirm = () =>
    run(async () => {
      const result = await unwatchThreadWithToken(threadId, token)
      if (category && alsoCategory) {
        await unwatchCategoryWithToken(category.id, token)
      }
      // If someone else is signed in, their own watch button stays as it is.
      if (unwatch.isViewer || !viewer) {
        threadPage.watchChanged(threadId, result)
      }
      toast.success(
        category && alsoCategory
          ? t('unwatchedBoth', { categoryName: category.name })
          : t('unwatchedThread')
      )
      forgetUnwatch()
    }, t('failed'))

  return (
    <PostDialog
      open={hydrated}
      icon={<EyeClosedIcon />}
      tone="amber"
      title={t('title')}
      description={t('description')}
      cancelLabel={t('keepWatching')}
      onClose={forgetUnwatch}
      button={
        <button
          type="button"
          className="btn-primary btn-s"
          disabled={busy}
          onClick={confirm}
        >
          {t('unwatch')}
        </button>
      }
    >
      {category && (
        <label className={styles.category}>
          <input
            type="checkbox"
            checked={alsoCategory}
            onChange={(event) => setAlsoCategory(event.target.checked)}
          />
          {t('alsoCategory', { categoryName: category.name })}
        </label>
      )}
    </PostDialog>
  )
}

function forgetUnwatch() {
  const url = new URL(window.location.href)
  url.searchParams.delete('unwatch')
  router.replace({
    url: url.pathname + url.search + url.hash,
    preserveScroll: true,
    preserveState: true,
    props: (current: Record<string, unknown>) => ({
      ...current,
      unwatch: null,
    }),
  })
}
