import React from 'react'
import type { ForumCategory } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ExerciseSelect } from '../common/ExerciseSelect'
import { ForumTracks } from '../common/ForumTracks'
import { LocalePicker } from '../common/LocalePicker'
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

// A new thread's title and category, above the editor, with the track and
// exercise for a category about tracks, or the language for Translation.
export function NewThreadFields({
  categories,
  data: { title, categoryId, trackSlug, exerciseSlug, locale },
  invalidField,
  onChange,
}: NewThreadFieldsProps) {
  const { t } = useAppTranslation(
    'components/forum/composer/NewThreadFields.tsx'
  )
  const isInvalid = (field: Problem['field']) =>
    invalidField === field || undefined
  const category = categories
    .flatMap((c) => [c, ...(c.subcategories ?? [])])
    .find((c) => c.id === categoryId)

  return (
    <div className={`${styles.fields} ${fields.compact}`}>
      <div className={styles.titleField}>
        <label htmlFor="composer-title" className={styles.label}>
          {t('title')}
        </label>
        <input
          id="composer-title"
          aria-invalid={isInvalid('title')}
          value={title}
          maxLength={255}
          placeholder={t('titlePlaceholder')}
          autoFocus
          onChange={(event) => onChange({ title: event.target.value })}
        />
      </div>
      <div data-invalid={isInvalid('categoryId')}>
        <div className={styles.label} aria-hidden="true">
          {t('category')}
        </div>
        <CategorySelect
          categories={categories}
          value={categoryId}
          onChange={(id) => onChange({ categoryId: id })}
        />
      </div>
      {category?.isLocaleSpecific && category.locales && (
        <div>
          <div className={styles.label} aria-hidden="true">
            {t('language')}
          </div>
          <LocalePicker
            ariaLabel={t('language')}
            noneLabel={t('noLanguage')}
            locales={category.locales}
            value={locale}
            onChange={(code) => onChange({ locale: code })}
          />
        </div>
      )}
      {category?.isTrackSpecific && (
        <TrackFields
          trackSlug={trackSlug}
          exerciseSlug={exerciseSlug}
          onChange={onChange}
        />
      )}
    </div>
  )
}

function TrackFields({
  trackSlug,
  exerciseSlug,
  onChange,
}: {
  trackSlug: string | null
  exerciseSlug: string | null
  onChange: NewThreadFieldsProps['onChange']
}) {
  const { t } = useAppTranslation(
    'components/forum/composer/NewThreadFields.tsx'
  )

  return (
    <>
      <div>
        <div className={styles.label} aria-hidden="true">
          {t('track')}
        </div>
        <ForumTracks>
          {(tracks) => (
            <TrackPicker
              ariaLabel={t('track')}
              generalLabel={t('noTrack')}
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
          {t('exercise')}
        </div>
        <ExerciseSelect
          ariaLabel={t('exercise')}
          trackSlug={trackSlug}
          value={exerciseSlug}
          onChange={(slug) => onChange({ exerciseSlug: slug })}
          dropUnlisted
        />
      </div>
    </>
  )
}
