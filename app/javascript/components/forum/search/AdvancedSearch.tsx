import React, { useId } from 'react'
import type { ForumCategory, ForumTrackOption } from '@/components/forum/types'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import {
  ForumSelect,
  categoryChoices,
  type SelectChoice,
} from '@/components/forum/common/ForumSelect'
import { useTrackExercises } from '@/hooks/forum/use-track-exercises'
import {
  readField,
  toggleValue,
  writeField,
  type SearchField,
} from '@/utils/forum/search-query'
import fields from '../common/Fields.module.css'
import styles from './AdvancedSearch.module.css'

interface AdvancedSearchProps {
  // The search text. The panel shows the filters in it, and changing a field
  // changes the text.
  value: string
  onChange: (value: string) => void
  categories: ForumCategory[]
  tracks: ForumTrackOption[]
  signedIn: boolean
}

const STATUSES: SelectChoice<string>[] = [
  { value: '', label: 'Any status' },
  { value: 'open', label: 'Open' },
  { value: 'closed', label: 'Closed' },
  { value: 'resolved', label: 'Solved' },
  { value: 'unresolved', label: 'Unsolved' },
  { value: 'noreplies', label: 'No replies' },
]

const ORDERS: SelectChoice<string>[] = [
  { value: '', label: 'Most relevant' },
  { value: 'latest', label: 'Latest activity' },
  { value: 'oldest', label: 'Oldest first' },
  { value: 'likes', label: 'Most liked' },
  { value: 'views', label: 'Most viewed' },
]

// Where to look, for everyone and for signed-in people.
const WHERE: { field: SearchField; value: string; label: string }[] = [
  { field: 'in', value: 'title', label: 'Titles only' },
  { field: 'in', value: 'first', label: 'Opening posts' },
  { field: 'in', value: 'replies', label: 'Replies' },
  { field: 'in', value: 'pinned', label: 'Pinned threads' },
  { field: 'with', value: 'images', label: 'Posts with images' },
]
const PERSONAL: { value: string; label: string }[] = [
  { value: 'posted', label: 'Threads I posted in' },
  { value: 'started', label: 'Threads I started' },
  { value: 'likes', label: 'Posts I liked' },
  { value: 'watching', label: 'Threads I am watching' },
  { value: 'unseen', label: 'Unread threads' },
]

// The advanced search panel: a field for each filter that the search box
// understands. It writes into the box's text, so the URL only ever holds q.
export function AdvancedSearch({
  value,
  onChange,
  categories,
  tracks,
  signedIn,
}: AdvancedSearchProps) {
  const id = useId()
  const first = (field: SearchField) => readField(value, field)[0] ?? ''
  const set = (field: SearchField, next: string) =>
    onChange(writeField(value, field, next ? [next] : []))
  const track = first('track')
  const exercises = useTrackExercises(
    track && track !== 'general' ? track : null
  )

  return (
    <div className={`${styles.panel} ${fields.compact}`}>
      <div>
        <div className={styles.label} aria-hidden="true">
          Category
        </div>
        <ForumSelect<string>
          ariaLabel="Category"
          choices={[
            { value: '', label: 'All categories' },
            ...categoryChoices(categories, (category) => category.path),
          ]}
          value={first('category')}
          onChange={(next) => set('category', next)}
        />
      </div>
      <div>
        <div className={styles.label} aria-hidden="true">
          Track
        </div>
        <TrackPicker
          ariaLabel="Track"
          anyLabel="Any track"
          tracks={tracks}
          value={track || null}
          onChange={(slug) => {
            // The exercise belongs to the track, so a new track clears it.
            const without = writeField(value, 'exercise', [])
            onChange(writeField(without, 'track', slug ? [slug] : []))
          }}
        />
      </div>
      {exercises && exercises.length > 0 && (
        <div>
          <div className={styles.label} aria-hidden="true">
            Exercise
          </div>
          <ForumSelect<string>
            ariaLabel="Exercise"
            choices={[
              { value: '', label: 'Any exercise' },
              ...exercises.map((e) => ({ value: e.slug, label: e.title })),
            ]}
            value={first('exercise')}
            onChange={(next) => set('exercise', next)}
          />
        </div>
      )}
      <div>
        <label htmlFor={`${id}-user`} className={styles.label}>
          Posted by
        </label>
        <input
          id={`${id}-user`}
          type="text"
          className={styles.input}
          placeholder="Handle"
          autoComplete="off"
          value={readField(value, 'user').join(', ')}
          onChange={(event) =>
            onChange(
              writeField(
                value,
                'user',
                event.target.value
                  .split(/[\s,]+/)
                  .map((handle) => handle.replace(/[^\w.-]/g, ''))
              )
            )
          }
        />
      </div>
      <div>
        <div className={styles.label} aria-hidden="true">
          Status
        </div>
        <ForumSelect<string>
          ariaLabel="Status"
          choices={STATUSES}
          value={first('status')}
          onChange={(next) => set('status', next)}
        />
      </div>
      <div>
        <div className={styles.label} aria-hidden="true">
          Sort by
        </div>
        <ForumSelect<string>
          ariaLabel="Sort by"
          choices={ORDERS}
          value={first('order')}
          onChange={(next) => set('order', next)}
        />
      </div>
      <div>
        <label htmlFor={`${id}-after`} className={styles.label}>
          Posted after
        </label>
        <input
          id={`${id}-after`}
          type="date"
          className={styles.input}
          value={dateValue(first('after'))}
          onChange={(event) => set('after', event.target.value)}
        />
      </div>
      <div>
        <label htmlFor={`${id}-before`} className={styles.label}>
          Posted before
        </label>
        <input
          id={`${id}-before`}
          type="date"
          className={styles.input}
          value={dateValue(first('before'))}
          onChange={(event) => set('before', event.target.value)}
        />
      </div>
      <div>
        <label htmlFor={`${id}-min`} className={styles.label}>
          At least this many posts
        </label>
        <input
          id={`${id}-min`}
          type="number"
          min={0}
          className={styles.input}
          value={first('minPosts')}
          onChange={(event) =>
            set(
              'minPosts',
              event.target.value === ''
                ? ''
                : String(Math.max(0, +event.target.value))
            )
          }
        />
      </div>
      <div role="group" aria-label="Look in" className={styles.options}>
        <div
          className={`${styles.label} ${styles.optionsLabel}`}
          aria-hidden="true"
        >
          Look in
        </div>
        {WHERE.map((option) => (
          <Option
            key={`${option.field}:${option.value}`}
            label={option.label}
            checked={readField(value, option.field).includes(option.value)}
            onChange={(on) =>
              onChange(toggleValue(value, option.field, option.value, on))
            }
          />
        ))}
        {signedIn &&
          PERSONAL.map((option) => (
            <Option
              key={option.value}
              label={option.label}
              checked={readField(value, 'in').includes(option.value)}
              onChange={(on) =>
                onChange(toggleValue(value, 'in', option.value, on))
              }
            />
          ))}
      </div>
    </div>
  )
}

function Option({
  label,
  checked,
  onChange,
}: {
  label: string
  checked: boolean
  onChange: (checked: boolean) => void
}) {
  return (
    <label className={styles.checkbox}>
      <input
        type="checkbox"
        checked={checked}
        onChange={(event) => onChange(event.target.checked)}
      />
      {label}
    </label>
  )
}

// A date input shows only a full date, and its day goes into the text as it is,
// so "Posted before" 2026-03-15 is `before:2026-03-15`, which stops at the start
// of that day.
// "2026" or "7" in the text stays there,
// and the field is empty until someone picks a date.
function dateValue(value: string): string {
  return /^\d{4}-\d{2}-\d{2}$/.test(value) ? value : ''
}
