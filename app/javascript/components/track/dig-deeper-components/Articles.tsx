// i18n-key-prefix: articles
// i18n-namespace: components/track/dig-deeper-components
import React, { useContext } from 'react'
import { ArticleSnippet, SectionHeader } from '.'
import { Article, DigDeeperDataContext } from '../DigDeeper'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export function Articles({ articles }: { articles: Article[] }): JSX.Element {
  const { exercise } = useContext(DigDeeperDataContext)
  const { t } = useAppTranslation('components/track/dig-deeper-components')

  return (
    <div className="dig-deeper-section articles">
      <SectionHeader
        title={t('sectionHeader.articles')}
        description={
          articles.length > 0
            ? t('sectionHeader.exploreMoreIdeas')
            : t('sectionHeader.noArticles', { exerciseTitle: exercise.title })
        }
        icon="dig-deeper-gradient"
      />

      <div className="snippets">
        {articles.length > 0 &&
          articles.map((i) => {
            return <ArticleSnippet key={i.title} article={i} />
          })}
      </div>
    </div>
  )
}
