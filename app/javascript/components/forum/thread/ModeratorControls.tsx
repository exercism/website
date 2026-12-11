import React, { useId, useState } from 'react'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { updateThreadKeys, type ThreadKeysChange } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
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
import { LocalePicker } from '../common/LocalePicker'
import { TrackPicker } from '../common/TrackPicker'
import { usePostSelection } from '@/hooks/forum/use-post-selection'
import { FlagIcon, LockIcon, MoveIcon, PinIcon, TrashIcon } from '../icons'
import { DeleteThreadButton } from './DeleteThreadButton'
import { formatCount } from '@/utils/forum/format'
import box from './SidebarBox.module.css'
import styles from './ModeratorControls.module.css'

type Moderation = NonNullable<ThreadsShowProps['moderation']>

/**
 * The moderators' box beside the thread. It has the thread's category, and its
 * track and exercise (in a category about tracks) or its language (in
 * Translation), as dropdowns, and Locked and Pinned as switches. Each change is
 * saved at once, and the page shows the thread that comes back. While a change
 * saves, only its own control is disabled, so the others don't grey out and
 * back. Changing the track also disables the exercise, whose list it changes.
 * The exercise dropdown lists the exercises of the thread's track. Move posts
 * lets them choose posts to move to a new or another thread, and Delete thread
 * deletes it with all its posts, after asking.
 */
export function ModeratorControls({
  thread,
  moderation,
  postsToCheck,
}: {
  thread: ForumThread
  moderation: Moderation
  // The numbers of the posts a moderator has to decide on, in order.
  postsToCheck: number[]
}) {
  const { t } = useAppTranslation(
    'components/forum/thread/ModeratorControls.tsx'
  )
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()
  const [saving, setSaving] = useState<keyof ThreadKeysChange | null>(null)
  const selection = usePostSelection()
  const isSelecting = selection.threadId === thread.id
  const locales = moderation.categories
    .flatMap((c) => [c, ...(c.subcategories ?? [])])
    .find((c) => c.id === thread.category.id)?.locales

  const save = <K extends keyof ThreadKeysChange>(
    key: K,
    value: ThreadKeysChange[K]
  ) => {
    if (busy) {
      return
    }
    setSaving(key)
    run(async () => {
      const { thread: changed } = await updateThreadKeys(thread.id, {
        [key]: value,
      })
      threadPage.threadChanged(changed)
    }, t('saveFailed')).finally(() => setSaving(null))
  }

  return (
    <section aria-labelledby="moderators-title" className={box.box}>
      <h2 id="moderators-title" className={box.title}>
        {t('title')}
      </h2>
      {postsToCheck.length > 0 && <PostsToCheck numbers={postsToCheck} />}
      <dl className={`${styles.editor} ${fields.compact}`}>
        <dt>{t('category')}</dt>
        <dd>
          <ForumSelect<string>
            ariaLabel={t('category')}
            choices={categoryChoicesWithCurrent(
              moderation.categories,
              thread.category
            )}
            value={thread.category.id}
            disabled={saving === 'categoryId'}
            onChange={(categoryId) => save('categoryId', categoryId)}
          />
        </dd>
        {thread.category.isLocaleSpecific && locales && (
          <>
            <dt>{t('language')}</dt>
            <dd>
              <LocalePicker
                ariaLabel={t('language')}
                noneLabel={t('noLanguage')}
                locales={locales}
                value={thread.locale}
                disabled={saving === 'locale'}
                onChange={(locale) => save('locale', locale)}
              />
            </dd>
          </>
        )}
        {thread.category.isTrackSpecific && (
          <>
            <dt>{t('track')}</dt>
            <dd>
              <ForumTracks>
                {(tracks) => (
                  <TrackPicker
                    ariaLabel={t('track')}
                    generalLabel={t('noTrack')}
                    tracks={tracks}
                    value={thread.track?.slug ?? null}
                    current={thread.track}
                    disabled={saving === 'trackSlug'}
                    onChange={(trackSlug) => save('trackSlug', trackSlug)}
                  />
                )}
              </ForumTracks>
            </dd>
            <dt>{t('exercise')}</dt>
            <dd>
              <ExerciseSelect
                ariaLabel={t('exercise')}
                trackSlug={thread.track?.slug ?? null}
                value={thread.exercise?.slug ?? null}
                currentTitle={thread.exercise?.title}
                disabled={saving === 'exerciseSlug' || saving === 'trackSlug'}
                onChange={(exerciseSlug) => save('exerciseSlug', exerciseSlug)}
              />
            </dd>
          </>
        )}
      </dl>

      <h3 className={styles.subtitle}>{t('thread')}</h3>
      <div className={styles.switches}>
        <Switch
          icon={<LockIcon />}
          label={t('locked')}
          hint={t('lockedHint')}
          checked={thread.isLocked}
          disabled={saving === 'locked'}
          onChange={(locked) => save('locked', locked)}
        />
        <Switch
          icon={<PinIcon />}
          label={t('pinned')}
          hint={t('pinnedHint')}
          checked={thread.isPinned}
          disabled={saving === 'pinned'}
          onChange={(pinned) => save('pinned', pinned)}
        />
      </div>

      <h3 className={styles.subtitle}>{t('posts')}</h3>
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
          {isSelecting ? t('stopChoosingPosts') : t('movePosts')}
        </button>
      </div>

      <div className={styles.posts}>
        <DeleteThreadButton
          thread={thread}
          className={`${styles.action} ${styles.danger}`}
        >
          <TrashIcon />
          {t('deleteThread')}
        </DeleteThreadButton>
      </div>
    </section>
  )
}

// How many of the thread's posts a moderator has to decide on, in amber like
// the band on each of them.
function PostsToCheck({ numbers }: { numbers: number[] }) {
  const { t } = useAppTranslation(
    'components/forum/thread/ModeratorControls.tsx'
  )

  return (
    <div className={styles.toCheck} role="status">
      <FlagIcon className={styles.toCheckIcon} />
      <span className={styles.toCheckText}>
        {t('postsToCheck', {
          count: numbers.length,
          formattedCount: formatCount(numbers.length),
        })}
      </span>
    </div>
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
