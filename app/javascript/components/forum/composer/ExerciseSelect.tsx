import React from 'react'
import { useTrackExercises } from '@/hooks/forum/use-track-exercises'
import { ForumSelect, type SelectChoice } from '../common/ForumSelect'

interface ExerciseSelectProps {
  // The exercises are the track's. With no track, there is nothing to choose.
  trackSlug: string | null
  value: string | null
  onChange: (exerciseSlug: string | null) => void
  // Shown for an exercise that isn't in the track's list, such as one that
  // is no longer available.
  currentTitle?: string
  // What no choice says, once there is a track.
  noneLabel?: string
  ariaLabel: string
  disabled?: boolean
}

export function ExerciseSelect({
  trackSlug,
  value,
  onChange,
  currentTitle,
  noneLabel = 'No exercise',
  ariaLabel,
  disabled,
}: ExerciseSelectProps) {
  const exercises = useTrackExercises(trackSlug)
  const listed = exercises?.some((exercise) => exercise.slug === value)

  const choices: SelectChoice<string | null>[] = [
    { value: null, label: trackSlug ? noneLabel : 'Choose a track first' },
  ]
  if (value && !listed) {
    choices.push({ value, label: currentTitle ?? value })
  }
  ;(exercises ?? []).forEach((exercise) =>
    choices.push({ value: exercise.slug, label: exercise.title })
  )

  return (
    <ForumSelect<string | null>
      ariaLabel={ariaLabel}
      choices={choices}
      value={value}
      onChange={onChange}
      disabled={disabled || !trackSlug || exercises === null}
    />
  )
}
