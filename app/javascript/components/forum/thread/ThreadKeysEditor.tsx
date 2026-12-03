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
import { ExerciseSelect } from '../composer/ExerciseSelect'
import { TrackPicker } from '../common/TrackPicker'
import fields from '../common/Fields.module.css'

type Moderation = NonNullable<ThreadsShowProps['moderation']>

/**
 * The category, track and exercise of a thread as dropdowns, for moderators.
 * Each change is saved at once, and the page shows the thread that comes back.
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
      <dd className={fields.select}>
        <div className="c-select">
          <select
            aria-label="Category"
            value={thread.category.id}
            disabled={busy}
            onChange={(event) =>
              save({ categoryId: Number(event.target.value) })
            }
          >
            <CategoryOptions
              categories={moderation.categories}
              current={thread.category.id}
              currentName={thread.category.name}
            />
          </select>
        </div>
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
          id="thread-exercise"
          ariaLabel="Exercise"
          trackSlug={thread.track?.slug ?? null}
          value={thread.exercise?.slug ?? null}
          currentTitle={thread.exercise?.title}
          disabled={busy}
          onChange={(exerciseSlug) => save({ exerciseSlug })}
        />
      </dd>
    </>
  )
}

// Subcategories are listed in a group under their parent.
function CategoryOptions({
  categories,
  current,
  currentName,
}: {
  categories: ForumCategory[]
  current: number
  currentName: string
}) {
  const listed = categories.some(
    (category) =>
      category.id === current ||
      (category.subcategories ?? []).some((child) => child.id === current)
  )
  return (
    <>
      {!listed && <option value={current}>{currentName}</option>}
      {categories.map((category) =>
        (category.subcategories ?? []).length > 0 ? (
          <optgroup key={category.id} label={category.name}>
            <option value={category.id}>{category.name}</option>
            {(category.subcategories ?? []).map((child) => (
              <option key={child.id} value={child.id}>
                {child.name}
              </option>
            ))}
          </optgroup>
        ) : (
          <option key={category.id} value={category.id}>
            {category.name}
          </option>
        )
      )}
    </>
  )
}
