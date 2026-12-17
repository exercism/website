// i18n-key-prefix: deepDiveVideo
// i18n-namespace: components/track/dig-deeper-components
import React, { useContext } from 'react'
import { DigDeeperDataContext } from '../DigDeeper'
import YoutubePlayerWithMutation from '@/components/common/YoutubePlayerWithMutation'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export function DeepDiveVideo() {
  const { exercise } = useContext(DigDeeperDataContext)
  const { t } = useAppTranslation('components/track/dig-deeper-components')

  if (!exercise || !exercise.deepDiveYoutubeId) {
    return null
  }

  return (
    <div className="deep-dive-video">
      <h3>
        {t('deepDiveVideo.deepDiveInto', { exerciseTitle: exercise.title })}
      </h3>
      <p>{exercise.deepDiveBlurb}</p>
      <div className="player">
        <YoutubePlayerWithMutation
          id={exercise.deepDiveYoutubeId}
          markAsSeenEndpoint={exercise.deepDiveMarkAsSeenEndpoint}
        />
      </div>
    </div>
  )
}
