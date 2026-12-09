import React, { useId } from 'react'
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
import { ForumTracks } from '../common/ForumTracks'
import { TrackPicker } from '../common/TrackPicker'
import { usePostSelection } from '@/hooks/forum/use-post-selection'
import { LockIcon, MoveIcon, PinIcon, ShieldIcon } from '../icons'
import box from './SidebarBox.module.css'
import styles from './ModeratorControls.module.css'

type Moderation = NonNullable<ThreadsShowProps['moderation']>

/**
 * The moderators' box beside the thread. It has the thread's category, track
 * and exercise as dropdowns, and buttons to close and pin it. Each change is
 * saved at once, and the page shows the thread that comes back. Closed and
 * Pinned are switches. The exercise
 * dropdown lists the exercises of the thread's track. Move posts lets them choose
 * posts to move to a new or another thread.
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
  const selection = usePostSelection()
  const isSelecting = selection.threadId === thread.id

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
          <ForumTracks>
            {(tracks) => (
              <TrackPicker
                ariaLabel="Track"
                generalLabel="No track"
                tracks={tracks}
                value={thread.track?.slug ?? null}
                current={thread.track}
                disabled={busy}
                onChange={(trackSlug) => save({ trackSlug })}
              />
            )}
          </ForumTracks>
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
      </dl>

      <h3 className={styles.subtitle}>Thread</h3>
      <div className={styles.switches}>
        <Switch
          icon={<LockIcon />}
          label="Closed"
          hint="Nobody can reply"
          checked={thread.isClosed}
          disabled={busy}
          onChange={(closed) => save({ closed })}
        />
        <Switch
          icon={<PinIcon />}
          label="Pinned"
          hint="At the top of its lists"
          checked={thread.isPinned}
          disabled={busy}
          onChange={(pinned) => save({ pinned })}
        />
      </div>

      <h3 className={styles.subtitle}>Posts</h3>
      <div className={styles.posts}>
        <button
          type="button"
          className={styles.action}
          aria-pressed={isSelecting}
          onClick={() =>
            isSelecting ? selection.stop() : selection.start(thread.id)
          }
        >
          <MoveIcon />
          {isSelecting ? 'Stop choosing posts' : 'Move posts'}
        </button>
        <p className={styles.hint}>
          Choose posts to move to a new or existing thread.
        </p>
      </div>
    </section>
  )
}

// A setting of the thread that is on or off, saved as soon as it changes.
function Switch({
  icon,
  label,
  hint,
  checked,
  disabled,
  onChange,
}: {
  icon: React.ReactNode
  label: string
  hint: string
  checked: boolean
  disabled: boolean
  onChange: (checked: boolean) => void
}) {
  const id = useId()
  return (
    <div className={styles.switchRow}>
      <span className={styles.switchIcon}>{icon}</span>
      <span className={styles.switchText}>
        <span id={id} className={styles.switchLabel}>
          {label}
        </span>
        <span className={styles.hint}>{hint}</span>
      </span>
      <button
        type="button"
        role="switch"
        aria-checked={checked}
        aria-labelledby={id}
        className={styles.switch}
        disabled={disabled}
        onClick={() => onChange(!checked)}
      />
    </div>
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
