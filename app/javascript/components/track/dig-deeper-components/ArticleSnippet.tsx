// i18n-key-prefix: articleSnippet
// i18n-namespace: components/track/dig-deeper-components
import React from 'react'
import { useHighlighting } from '@/hooks/use-syntax-highlighting'
import Credits from '@/components/common/Credits'
import { Article } from '../DigDeeper'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export function ArticleSnippet({ article }: { article: Article }): JSX.Element {
  const codeBlockRef = useHighlighting<HTMLPreElement>(article.snippetHtml)
  const { t } = useAppTranslation('components/track/dig-deeper-components')

  return (
    <a href={article.links.self} className="dig-deeper-snippet">
      <pre ref={codeBlockRef}>
        <div
          className="snippet-html"
          dangerouslySetInnerHTML={{ __html: article.snippetHtml }}
          style={{
            textOverflow: 'ellipsis',
            whiteSpace: 'nowrap',
          }}
        />
      </pre>
      <h5>{article.title}</h5>
      <p>{article.blurb}</p>
      <Credits
        topLabel="author"
        topCount={article.numAuthors}
        bottomLabel="contributor"
        bottomCount={article.numContributors}
        users={article.users}
        className="credits-text"
      />
    </a>
  )
}
