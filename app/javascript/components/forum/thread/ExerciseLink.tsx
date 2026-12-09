import React from 'react'
import { ExerciseIcon } from '@/components/common/ExerciseIcon'
import { TrackIcon } from '@/components/common/TrackIcon'
import type { ForumThreadExercise, ForumTrack } from '@/components/forum/types'
import styles from './ExerciseLink.module.css'

// The exercise the thread is about, as one big link.
export function ExerciseLink({
  track,
  exercise,
}: {
  track: ForumTrack
  exercise: ForumThreadExercise
}) {
  return (
    <a href={exercise.url} className={styles.exercise}>
      <ExerciseIcon
        iconUrl={exercise.iconUrl}
        className={styles.exerciseIcon}
      />
      <span className={styles.exerciseText}>
        <span className={styles.exerciseTitle}>{exercise.title}</span>
        <span className={styles.exerciseTrack}>
          <TrackIcon
            iconUrl={track.iconUrl}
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
