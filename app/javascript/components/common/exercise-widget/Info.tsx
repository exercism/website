// i18n-key-prefix: info
// i18n-namespace: components/common/exercise-widget
import React from 'react'
import { TrackIcon } from '../TrackIcon'
import { Exercise, Track, SolutionForStudent } from '../../types'
import { Icon, GraphicalIcon } from '../../common'
import { SolutionStatusTag } from './SolutionStatusTag'
import { ExerciseStatusTag } from './ExerciseStatusTag'
import { ExerciseTypeTag } from './ExerciseTypeTag'
import { Difficulty } from './Difficulty'
import { Outdated } from './info/Outdated'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { Trans } from 'react-i18next'

export const Info = ({
  exercise,
  track,
  solution,
  renderBlurb,
  isSkinny,
}: {
  exercise: Exercise
  track?: Track
  solution?: SolutionForStudent
  renderBlurb: boolean
  isSkinny: boolean
}): JSX.Element => {
  const { t } = useAppTranslation('components/common/exercise-widget')
  return (
    <div className="--info">
      <div className="--title">
        {exercise.title}
        {track && !isSkinny ? (
          <div className="--track">
            <Trans
              ns="components/common/exercise-widget"
              i18nKey="info.titleInTrack"
              values={{ trackTitle: track.title }}
              components={[
                <TrackIcon
                  key="trackIcon"
                  iconUrl={track.iconUrl}
                  title={track.title}
                />,
                <div key="trackTitle" className="--track-title">
                  {track.title}
                </div>,
              ]}
            />
          </div>
        ) : null}
        {solution && solution.hasNotifications ? (
          <div className="c-notification-dot">
            <span className="sr-only">{t('info.hasNotifications')}</span>
          </div>
        ) : null}

        {solution && solution.isOutOfDate ? <Outdated /> : null}
      </div>
      {exercise.isRecommended && !isSkinny ? (
        <div className="--recommended-tag">
          {t('exerciseStatusTag.recommended')}
        </div>
      ) : null}
      {renderBlurb && !isSkinny ? (
        <div className="--blurb">{exercise.blurb}</div>
      ) : null}
      {isSkinny ? null : (
        <div className="--data">
          <div className="--status">
            {solution ? (
              <SolutionStatusTag status={solution.status} size="small" />
            ) : (
              <ExerciseStatusTag exercise={exercise} size="small" />
            )}

            {solution && solution.numIterations > 0 ? (
              <div className="--iterations-count">
                <GraphicalIcon icon="iteration" />
                {t('info.iterationsCount', { count: solution.numIterations })}
              </div>
            ) : null}

            {solution && solution.mentoringStatus == 'requested' ? (
              <Icon
                icon="mentoring-status-requested"
                alt={t('mentoringStatus.requested')}
                className="--mentoring-status"
              />
            ) : solution && solution.mentoringStatus == 'in_progress' ? (
              <Icon
                icon="mentoring-status-in-progress"
                alt={t('mentoringStatus.inProgress')}
                className="--mentoring-status"
              />
            ) : solution && solution.mentoringStatus == 'finished' ? (
              <Icon
                icon="mentoring-status-finished"
                alt={t('mentoringStatus.finished')}
                className="--mentoring-status"
              />
            ) : null}
          </div>

          {exercise.type == 'practice' ? (
            <Difficulty difficulty={exercise.difficulty} size="small" />
          ) : (
            <ExerciseTypeTag type={exercise.type} size="small" />
          )}
        </div>
      )}
    </div>
  )
}
