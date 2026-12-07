import React, { useState } from 'react'
import toast from 'react-hot-toast'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import {
  ForumRequestError,
  updateThreadKeys,
  type ThreadKeysChange,
} from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import type {
  ForumCategory,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'
import { LockIcon, PinIcon, UnlockIcon, UnpinIcon } from '../icons'
import styles from './ThreadGlance.module.css'
import { ExerciseSelect } from '../composer/ExerciseSelect'
import { TrackPicker } from '../common/TrackPicker'
import {
  ForumSelect,
  categoryChoices,
  type SelectChoice,
} from '../common/ForumSelect'

type Moderation = NonNullable<ThreadsShowProps['moderation']>

/**
 * The category, track and exercise of a thread as dropdowns, with buttons to
 * close and pin it, for moderators. Each change is saved at once, and the page shows the thread that comes back.
 * The exercise dropdown lists the exercises of the thread's track.
 */
export function ThreadKeysEditor({
  thread,
  moderation,
}: {
  thread: ForumThread
  moderation: Moderation
}) {
  const threadPage = useThreadPageUpdates()
  const [busy, setBusy] = useState(false)

  const save = async (change: ThreadKeysChange) => {
    setBusy(true)
    try {
      const { thread: changed } = await updateThreadKeys(thread.id, change)
      threadPage.threadChanged(changed)
    } catch (error) {
      if (error instanceof ForumRequestError) {
        toast.error(error.message)
      } else {
        reportError(error)
        toast.error("We couldn't save that. Please try again.")
      }
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      <dt>Category</dt>
      <dd>
        <ForumSelect<number>
          ariaLabel="Category"
          choices={categoryChoicesWithCurrent(
            moderation.categories,
            thread.category
          )}
          value={thread.category.id}
          disabled={busy}
          onChange={(categoryId) => save({ categoryId })}
        />
      </dd>
      <dt>Track</dt>
      <dd>
        <TrackPicker
          ariaLabel="Track"
          generalLabel="General (no track)"
          tracks={moderation.tracks}
          value={thread.track?.slug ?? null}
          currentTitle={thread.track?.title}
          disabled={busy}
          onChange={(trackSlug) => save({ trackSlug })}
        />
      </dd>
      <dt>Exercise</dt>
      <dd>
        <ExerciseSelect
          ariaLabel="Exercise"
          trackSlug={thread.track?.slug ?? null}
          value={thread.exercise?.slug ?? null}
          currentTitle={thread.exercise?.title}
          disabled={busy}
          onChange={(exerciseSlug) => save({ exerciseSlug })}
        />
      </dd>
      <dt>Moderation</dt>
      <dd className={styles.actions}>
        <button
          type="button"
          className={styles.action}
          disabled={busy}
          onClick={() => save({ closed: !thread.isClosed })}
        >
          {thread.isClosed ? <UnlockIcon /> : <LockIcon />}
          {thread.isClosed ? 'Reopen thread' : 'Close thread'}
        </button>
        <button
          type="button"
          className={styles.action}
          disabled={busy}
          onClick={() => save({ pinned: !thread.isPinned })}
        >
          {thread.isPinned ? <UnpinIcon /> : <PinIcon />}
          {thread.isPinned ? 'Unpin thread' : 'Pin thread'}
        </button>
      </dd>
    </>
  )
}

// The categories moderators can move a thread to, and the thread's own
// category if it isn't one of them.
function categoryChoicesWithCurrent(
  categories: ForumCategory[],
  current: ForumThread['category']
): SelectChoice<number>[] {
  const choices = categoryChoices(categories, (category) => category.id)
  if (!choices.some((choice) => choice.value === current.id)) {
    choices.unshift({ value: current.id, label: current.name })
  }
  return choices
}
