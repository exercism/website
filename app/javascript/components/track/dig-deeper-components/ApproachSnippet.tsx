// i18n-key-prefix: approachSnippet
// i18n-namespace: components/track/dig-deeper-components
import React, { useContext } from 'react'
import Credits from '@/components/common/Credits'
import { useHighlighting } from '@/hooks/use-syntax-highlighting'
import { Approach, DigDeeperDataContext } from '../DigDeeper'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export function ApproachSnippet({
  approach,
}: {
  approach: Approach
}): JSX.Element {
  const codeBlockRef = useHighlighting<HTMLPreElement>(approach.snippet)
  const { t } = useAppTranslation('components/track/dig-deeper-components')

  const { track } = useContext(DigDeeperDataContext)

  return (
    <a href={approach.links.self} className="dig-deeper-snippet">
      <pre ref={codeBlockRef}>
        {/* 
        show 8 lines of code in code block:
        (14 * 1.6) * 8 = 
        179.20000000000002 
        */}
        <code className={track.slug} style={{ textOverflow: 'ellipsis' }}>
          {approach.snippet}
        </code>
      </pre>
      <h5>{approach.title}</h5>
      <p>{approach.blurb}</p>
      <Credits
        topLabel="author"
        topCount={approach.numAuthors}
        bottomLabel="contributor"
        bottomCount={approach.numContributors}
        users={approach.users}
        className="credits-text"
      />
    </a>
  )
}
