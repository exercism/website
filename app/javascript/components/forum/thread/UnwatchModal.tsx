import React, { useEffect } from 'react'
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
  const categoryName = category?.name

  // An email about a new thread came from a category the person watches, so
  // the modal offers to stop watching the category. Any other email came
  // from the thread.
  const confirm = () =>
    run(async () => {
      if (category) {
        await unwatchCategoryWithToken(category.id, token)
        toast.success(t('category.unwatched', { categoryName }))
      } else {
        const result = await unwatchThreadWithToken(threadId, token)
        // If someone else is signed in, their own watch button stays as it is.
        if (unwatch.isViewer || !viewer) {
          threadPage.watchChanged(threadId, result)
        }
        toast.success(t('thread.unwatched'))
      }
      forgetUnwatch()
    }, t('failed'))

  return (
    <PostDialog
      open={hydrated}
      icon={<EyeClosedIcon />}
      tone="amber"
      title={
        category ? t('category.title', { categoryName }) : t('thread.title')
      }
      description={
        category
          ? t('category.description', { categoryName })
          : t('thread.description')
      }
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
    />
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
