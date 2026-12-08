import React from 'react'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { updateThreadKeys, type ThreadKeysChange } from '@/utils/forum/api'
import type {
  ForumCategory,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'
import { ExerciseSelect } from '../common/ExerciseSelect'
import fields from '../common/Fields.module.css'
import {
  ForumSelect,
  categoryChoices,
  type SelectChoice,
} from '../common/ForumSelect'
import { TrackPicker } from '../common/TrackPicker'
import { LockIcon, PinIcon, ShieldIcon, UnlockIcon, UnpinIcon } from '../icons'
import box from './SidebarBox.module.css'
import styles from './ModeratorControls.module.css'

type Moderation = NonNullable<ThreadsShowProps['moderation']>

/**
 * The moderators' box beside the thread. It has the thread's category, track
 * and exercise as dropdowns, and buttons to close and pin it. Each change is
 * saved at once, and the page shows the thread that comes back. The exercise
 * dropdown lists the exercises of the thread's track.
 */
export function ModeratorControls({
  thread,
  moderation,
}: {
  thread: ForumThread
  moderation: Moderation
}) {
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()

  const save = (change: ThreadKeysChange) =>
    run(async () => {
      const { thread: changed } = await updateThreadKeys(thread.id, change)
      threadPage.threadChanged(changed)
    }, "We couldn't save that. Please try again.")

  return (
    <section aria-labelledby="moderators-title" className={box.box}>
      <h2 id="moderators-title" className={box.title}>
        <ShieldIcon className={styles.titleIcon} />
        Moderator Controls
      </h2>
      <dl className={`${styles.editor} ${fields.compact}`}>
        <dt>Category</dt>
        <dd>
          <ForumSelect<string>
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
            generalLabel="No track"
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
      </dl>
    </section>
  )
}

// The categories moderators can move a thread to, and the thread's own
// category if it isn't one of them.
function categoryChoicesWithCurrent(
  categories: ForumCategory[],
  current: ForumThread['category']
): SelectChoice<string>[] {
  const choices = categoryChoices(categories, (category) => category.id)
  if (!choices.some((choice) => choice.value === current.id)) {
    choices.unshift({ value: current.id, label: current.name })
  }
  return choices
}
