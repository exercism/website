import React, { useContext } from 'react'
import { Icon } from '@/components/common'
import { ApproachIntroduction } from '../DiggingDeeper'
import { DigDeeperDataContext } from '../../DigDeeper'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export function NoIntroductionYet({
  introduction,
}: {
  introduction: ApproachIntroduction
}): JSX.Element {
  const { t } = useAppTranslation(
    'components/track/dig-deeper-components/no-content-yet'
  )
  const { exercise } = useContext(DigDeeperDataContext)
  return (
    <section className="introduction-card">
      <h2>{t('noIntroductionYet.digDeeper')}</h2>

      <div className="none">
        {t('noIntroductionYet.thereAreNoIntroductionNotesForExerciseTitle', {
          exerciseTitle: exercise.title,
        })}
      </div>
      <div className="contribute">
        {t('noIntroductionYet.wantToContribute')}&nbsp;
        <a href={introduction.links.edit}>
          <span>{t('noIntroductionYet.youCanDoItHere')}</span>
          &nbsp;
          <Icon
            className="action-icon"
            icon={'new-tab'}
            alt={'open in a new tab'}
          />
        </a>
      </div>
    </section>
  )
}
