// i18n-key-prefix: diggingDeeper
// i18n-namespace: components/track/dig-deeper-components
import React from 'react'
import { GraphicalIcon, Icon } from '@/components/common'
import Credits from '@/components/common/Credits'
import { User } from '@/components/types'
import { NoIntroductionYet } from '.'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export type ApproachIntroduction = {
  html: string
  users: User[]
  links: {
    edit: string
  }
  numAuthors: number
  numContributors: number
}

export function DiggingDeeper({
  introduction,
}: {
  introduction: ApproachIntroduction
}): JSX.Element {
  const { t } = useAppTranslation('components/track/dig-deeper-components')

  return (
    <div className="introduction">
      {introduction.html.length > 0 ? (
        <>
          <section className="introduction-card">
            <h2>{t('diggingDeeper.digDeeper')}</h2>
            <div
              className="c-textual-content --base dig-deeper-introduction"
              dangerouslySetInnerHTML={{ __html: introduction.html }}
            />
          </section>

          <DiggingDeeperFooter introduction={introduction} />
        </>
      ) : (
        <NoIntroductionYet introduction={introduction} />
      )}
    </div>
  )
}

function DiggingDeeperFooter({
  introduction,
}: {
  introduction: ApproachIntroduction
}): JSX.Element {
  const { t } = useAppTranslation('components/track/dig-deeper-components')

  return (
    <footer className="introduction-footer">
      <div className="credits">
        <Credits
          topCount={introduction.numAuthors}
          topLabel="author"
          bottomCount={introduction.numContributors}
          bottomLabel="contributor"
          className="credits-text"
          users={introduction.users}
        />
      </div>
      <a
        href={introduction.links.edit}
        target="_blank"
        rel="noreferrer"
        className="edit-link"
      >
        <GraphicalIcon
          height={24}
          width={24}
          icon="external-site-github"
          className="github-icon"
        />
        {t('diggingDeeper.editViaGitHub')}
        <Icon
          className="action-icon"
          icon="new-tab"
          alt={t('diggingDeeper.linkOpensInNewTab')}
        />
      </a>
    </footer>
  )
}
