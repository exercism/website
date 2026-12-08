import React from 'react'
import { ExerciseIcon } from '@/components/common/ExerciseIcon'
import { TrackIcon } from '@/components/common/TrackIcon'
import type { ForumExercise, ForumTrack } from '@/components/forum/types'
import { placeholderIconUrl } from '@/utils/forum/placeholders'
import styles from './ExerciseLink.module.css'

// The exercise the thread is about, as one big link.
export function ExerciseLink({
  track,
  exercise,
}: {
  track: ForumTrack
  exercise: ForumExercise
}) {
  return (
    <a
      href={`/tracks/${track.slug}/exercises/${exercise.slug}`}
      className={styles.exercise}
    >
      <ExerciseIcon
        iconUrl={placeholderIconUrl('exercises', exercise.slug)}
        className={styles.exerciseIcon}
      />
      <span className={styles.exerciseText}>
        <span className={styles.exerciseTitle}>{exercise.title}</span>
        <span className={styles.exerciseTrack}>
          <TrackIcon
            iconUrl={placeholderIconUrl('tracks', track.slug)}
            title={track.title}
            className={styles.trackIcon}
          />
          {track.title} exercise
        </span>
      </span>
      <span className={styles.open}>
        Open <span aria-hidden="true">→</span>
      </span>
    </a>
  )
}
