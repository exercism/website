import React from 'react'
import { Trans } from 'react-i18next'
import { ExerciseIcon } from '@/components/common/ExerciseIcon'
import { TrackIcon } from '@/components/common/TrackIcon'
import type { ForumThreadExercise, ForumTrack } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ExerciseLink.module.css'

// The exercise the thread is about, as one big link.
export function ExerciseLink({
  track,
  exercise,
}: {
  track: ForumTrack
  exercise: ForumThreadExercise
}) {
  const { t } = useAppTranslation('components/forum/thread/ExerciseLink.tsx')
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
          {t('trackExercise', { track: track.title })}
        </span>
      </span>
      <span className={styles.open}>
        <Trans
          i18nKey="open"
          ns="components/forum/thread/ExerciseLink.tsx"
          components={{ arrow: <span aria-hidden="true" /> }}
        />
      </span>
    </a>
  )
}
