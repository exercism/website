import React, { useId, useState } from 'react'
import type { ForumCategory } from '@/components/forum/types'
import { ForumTracks } from '@/components/forum/common/ForumTracks'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import {
  ForumSelect,
  categoryChoices,
  type SelectChoice,
} from '@/components/forum/common/ForumSelect'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import {
  readField,
  toggleValue,
  writeField,
  type SearchField,
} from '@/utils/forum/search-query'
import { ExerciseSelect } from '../common/ExerciseSelect'
import fields from '../common/Fields.module.css'
import { Field, FieldLabel } from './Field'
import styles from './AdvancedSearch.module.css'

interface AdvancedSearchProps {
  // The search text. The panel shows the filters in it, and changing a field
  // changes the text.
  value: string
  onChange: (value: string) => void
  categories: ForumCategory[]
  signedIn: boolean
}

// The values of "status:". The labels are keys under "statuses".
const STATUSES = ['', 'open', 'locked', 'resolved', 'unresolved', 'noreplies']

// The values of "order:". The labels are keys under "orders".
const ORDERS = ['', 'latest', 'oldest', 'likes', 'views']

// The values of "in:" for a signed-in person's own threads.
const YOUR_THREADS = ['posted', 'started', 'watching']

// The advanced search panel: fields for the common filters. The box
// understands more of them. It writes into the box's text, so the URL only ever holds q.
export function AdvancedSearch({
  value,
  onChange,
  categories,
  signedIn,
}: AdvancedSearchProps) {
  const { t } = useAppTranslation('components/forum/search/AdvancedSearch.tsx')
  const id = useId()
  const statuses: SelectChoice<string>[] = STATUSES.map((status) => ({
    value: status,
    label: t(`statuses.${status || 'any'}`),
  }))
  const orders: SelectChoice<string>[] = ORDERS.map((order) => ({
    value: order,
    label: t(`orders.${order || 'relevance'}`),
  }))
  const first = (field: SearchField) => readField(value, field)[0] ?? ''
  const set = (field: SearchField, next: string) =>
    onChange(writeField(value, field, next ? [next] : []))
  const track = first('track')
  const [handles, setHandles] = useHandlesText(value)

  return (
    <div className={`${styles.panel} ${fields.compact}`}>
      <Field label={t('category')}>
        <ForumSelect<string>
          ariaLabel={t('category')}
          choices={[
            { value: '', label: t('allCategories') },
            ...categoryChoices(categories, (category) => category.path),
          ]}
          value={first('category')}
          onChange={(next) => set('category', next)}
        />
      </Field>
      <Field label={t('track')}>
        <ForumTracks>
          {(tracks) => (
            <TrackPicker
              ariaLabel={t('track')}
              anyLabel={t('anyTrack')}
              tracks={tracks}
              value={track || null}
              onChange={(slug) => {
                // The exercise belongs to the track, so a new track clears it.
                const without = writeField(value, 'exercise', [])
                onChange(writeField(without, 'track', slug ? [slug] : []))
              }}
            />
          )}
        </ForumTracks>
      </Field>
      <Field label={t('exercise')}>
        <ExerciseSelect
          ariaLabel={t('exercise')}
          noneLabel={t('anyExercise')}
          trackSlug={track && track !== 'general' ? track : null}
          value={first('exercise') || null}
          onChange={(slug) => set('exercise', slug ?? '')}
        />
      </Field>
      <Field label={t('postedBy')} htmlFor={`${id}-user`}>
        <input
          id={`${id}-user`}
          type="text"
          className={styles.input}
          placeholder={t('handle')}
          autoComplete="off"
          value={handles}
          onChange={(event) => onChange(setHandles(event.target.value))}
        />
      </Field>
      <Field label={t('status')}>
        <ForumSelect<string>
          ariaLabel={t('status')}
          choices={statuses}
          value={first('status')}
          onChange={(next) => set('status', next)}
        />
      </Field>
      <Field label={t('sortBy')}>
        <ForumSelect<string>
          ariaLabel={t('sortBy')}
          choices={orders}
          value={first('order')}
          onChange={(next) => set('order', next)}
        />
      </Field>
      <Field label={t('postedAfter')} htmlFor={`${id}-after`}>
        <input
          id={`${id}-after`}
          type="date"
          className={styles.input}
          value={dateValue(first('after'))}
          onChange={(event) => set('after', event.target.value)}
        />
      </Field>
      <Field label={t('postedBefore')} htmlFor={`${id}-before`}>
        <input
          id={`${id}-before`}
          type="date"
          className={styles.input}
          value={dateValue(first('before'))}
          onChange={(event) => set('before', event.target.value)}
        />
      </Field>
      <Field label={t('minPosts')} htmlFor={`${id}-min`}>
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
      </Field>
      {signedIn && (
        <div
          role="group"
          aria-label={t('yourThreads.label')}
          className={styles.options}
        >
          <FieldLabel className={styles.optionsLabel}>
            {t('yourThreads.label')}
          </FieldLabel>
          {YOUR_THREADS.map((option) => (
            <label key={option} className={styles.checkbox}>
              <input
                type="checkbox"
                checked={readField(value, 'in').includes(option)}
                onChange={(event) =>
                  onChange(
                    toggleValue(value, 'in', option, event.target.checked)
                  )
                }
              />
              {t(`yourThreads.${option}`)}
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
