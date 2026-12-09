import React, { useEffect } from 'react'
import { useTrackExercises } from '@/hooks/forum/use-track-exercises'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ForumSelect, type SelectChoice } from './ForumSelect'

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
  // Clears an exercise that the loaded list doesn't have, such as one from a
  // link. If the list can't be loaded, it is empty, and the exercise stays.
  dropUnlisted?: boolean
}

export function ExerciseSelect({
  trackSlug,
  value,
  onChange,
  currentTitle,
  noneLabel,
  ariaLabel,
  disabled,
  dropUnlisted,
}: ExerciseSelectProps) {
  const { t } = useAppTranslation('components/forum/common/ExerciseSelect.tsx')
  const exercises = useTrackExercises(trackSlug)
  const listed = exercises?.some((exercise) => exercise.slug === value)

  const isDropped =
    dropUnlisted && value !== null && !listed && (exercises?.length ?? 0) > 0
  useEffect(() => {
    if (isDropped) {
      onChange(null)
    }
    // onChange is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [isDropped])

  const choices: SelectChoice<string | null>[] = [
    {
      value: null,
      label: trackSlug ? noneLabel ?? t('noExercise') : t('chooseTrackFirst'),
    },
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
