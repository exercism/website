import React, { useId, useState } from 'react'
import type { ForumCategory, ForumTrackOption } from '@/components/forum/types'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import {
  ForumSelect,
  categoryChoices,
  type SelectChoice,
} from '@/components/forum/common/ForumSelect'
import {
  readField,
  toggleValue,
  writeField,
  type SearchField,
} from '@/utils/forum/search-query'
import { ExerciseSelect } from '../common/ExerciseSelect'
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

// The values of "in:" for a signed-in person's own threads.
const YOUR_THREADS: { value: string; label: string }[] = [
  { value: 'posted', label: 'Threads I posted in' },
  { value: 'started', label: 'Threads I started' },
  { value: 'watching', label: "Threads I'm watching" },
]

// The advanced search panel: fields for the common filters. The box
// understands more of them. It writes into the box's text, so the URL only ever holds q.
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
  const [handles, setHandles] = useHandlesText(value)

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
      <div>
        <div className={styles.label} aria-hidden="true">
          Exercise
        </div>
        <ExerciseSelect
          ariaLabel="Exercise"
          noneLabel="Any exercise"
          trackSlug={track && track !== 'general' ? track : null}
          value={first('exercise') || null}
          onChange={(slug) => set('exercise', slug ?? '')}
        />
      </div>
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
          value={handles}
          onChange={(event) => onChange(setHandles(event.target.value))}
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
      {signedIn && (
        <div role="group" aria-label="Your threads" className={styles.options}>
          <div
            className={`${styles.label} ${styles.optionsLabel}`}
            aria-hidden="true"
          >
            Your threads
          </div>
          {YOUR_THREADS.map((option) => (
            <label key={option.value} className={styles.checkbox}>
              <input
                type="checkbox"
                checked={readField(value, 'in').includes(option.value)}
                onChange={(event) =>
                  onChange(
                    toggleValue(value, 'in', option.value, event.target.checked)
                  )
                }
              />
              {option.label}
            </label>
          ))}
        </div>
      )}
    </div>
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

// The text in "Posted by", which can hold a comma or a space that the search
// text has no token for yet. It follows the search text when the handles in it
// change from outside, such as when a bubble is removed. Setting it returns the
// new search text.
function useHandlesText(value: string): [string, (text: string) => string] {
  const inValue = readField(value, 'user').join(', ')
  const [text, setText] = useState(inValue)
  // The handles that the text stood for when it was last set.
  const [written, setWritten] = useState(inValue)
  if (inValue !== written) {
    setWritten(inValue)
    setText(inValue)
  }

  const set = (next: string) => {
    const nextValue = writeField(
      value,
      'user',
      next.split(/[\s,]+/).map((handle) => handle.replace(/[^\w.-]/g, ''))
    )
    setText(next)
    setWritten(readField(nextValue, 'user').join(', '))
    return nextValue
  }

  return [text, set]
}
