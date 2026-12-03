import React from 'react'
import { useTrackExercises } from '@/hooks/forum/use-track-exercises'
import fields from '../common/Fields.module.css'

interface ExerciseSelectProps {
  id: string
  // The exercises are the track's. With no track, there is nothing to choose.
  trackSlug: string | null
  value: string | null
  onChange: (exerciseSlug: string | null) => void
  // Shown for an exercise that isn't in the track's list, such as one that
  // is no longer available.
  currentTitle?: string
  ariaLabel?: string
  disabled?: boolean
}

export function ExerciseSelect({
  id,
  trackSlug,
  value,
  onChange,
  currentTitle,
  ariaLabel,
  disabled,
}: ExerciseSelectProps) {
  const exercises = useTrackExercises(trackSlug)
  const listed = exercises?.some((exercise) => exercise.slug === value)

  return (
    <div className={fields.select}>
      <div className="c-select">
        <select
          id={id}
          aria-label={ariaLabel}
          value={value ?? ''}
          disabled={disabled || !trackSlug || exercises === null}
          onChange={(event) => onChange(event.target.value || null)}
        >
          <option value="">
            {trackSlug ? 'No exercise' : 'Choose a track first'}
          </option>
          {value && !listed && (
            <option value={value}>{currentTitle ?? value}</option>
          )}
          {(exercises ?? []).map((exercise) => (
            <option key={exercise.slug} value={exercise.slug}>
              {exercise.title}
            </option>
          ))}
        </select>
      </div>
    </div>
  )
}
