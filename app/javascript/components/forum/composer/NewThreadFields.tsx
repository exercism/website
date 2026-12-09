import React from 'react'
import type { ForumCategory } from '@/components/forum/types'
import { ExerciseSelect } from '../common/ExerciseSelect'
import { ForumTracks } from '../common/ForumTracks'
import { TrackPicker } from '../common/TrackPicker'
import fields from '../common/Fields.module.css'
import { CategorySelect } from './CategorySelect'
import type { ComposerData, Problem } from './composer-target'
import styles from './NewThreadFields.module.css'

interface NewThreadFieldsProps {
  categories: ForumCategory[]
  data: ComposerData
  // The field to mark in red.
  invalidField?: Problem['field']
  onChange: (changes: Partial<ComposerData>) => void
}

// A new thread's title, category, track and exercise, above the editor.
export function NewThreadFields({
  categories,
  data: { title, categoryId, trackSlug, exerciseSlug },
  invalidField,
  onChange,
}: NewThreadFieldsProps) {
  const isInvalid = (field: Problem['field']) =>
    invalidField === field || undefined

  return (
    <div className={`${styles.fields} ${fields.compact}`}>
      <div className={styles.titleField}>
        <label htmlFor="composer-title" className={styles.label}>
          Title
        </label>
        <input
          id="composer-title"
          aria-invalid={isInvalid('title')}
          value={title}
          maxLength={255}
          placeholder="Add a descriptive title to give context"
          autoFocus
          onChange={(event) => onChange({ title: event.target.value })}
        />
      </div>
      <div data-invalid={isInvalid('categoryId')}>
        <div className={styles.label} aria-hidden="true">
          Category
        </div>
        <CategorySelect
          categories={categories}
          value={categoryId}
          onChange={(id) => onChange({ categoryId: id })}
        />
      </div>
      <div>
        <div className={styles.label} aria-hidden="true">
          Track (optional)
        </div>
        <ForumTracks>
          {(tracks) => (
            <TrackPicker
              ariaLabel="Track (optional)"
              generalLabel="No track"
              tracks={tracks}
              value={trackSlug}
              // A track slug from a link or an old draft is only kept if the
              // track is one the composer offers. An exercise belongs to one
              // track.
              dropUnlisted
              onChange={(slug) =>
                onChange({ trackSlug: slug, exerciseSlug: null })
              }
            />
          )}
        </ForumTracks>
      </div>
      <div>
        <div className={styles.label} aria-hidden="true">
          Exercise (optional)
        </div>
        <ExerciseSelect
          ariaLabel="Exercise (optional)"
          trackSlug={trackSlug}
          value={exerciseSlug}
          onChange={(slug) => onChange({ exerciseSlug: slug })}
          dropUnlisted
        />
      </div>
    </div>
  )
}
