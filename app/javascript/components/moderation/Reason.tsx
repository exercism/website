import React from 'react'
import { jevVerdict, reporterHistory } from './copy'
import type { ReviewItem } from './types'

// One reason a moderator is looking at something: a report or Jev's verdict.
// A reporter's history helps moderators spot people who report things that are fine.
export function Reason({ item }: { item: ReviewItem }): JSX.Element {
  const history = item.reporter ? reporterHistory(item.reporter) : null

  return (
    <li className="reason">
      <span className={`source --${item.source}`}>
        {item.reporter
          ? 'Report'
          : item.source === 'jev'
          ? 'Classifier'
          : 'System'}
      </span>
      <span className="text">
        {item.reporter ? (
          <>
            <a href={item.reporter.links.profile}>{item.reporter.handle}</a>
            {item.reason ? <>: {item.reason}</> : null}
          </>
        ) : item.source === 'jev' ? (
          jevVerdict(item)
        ) : (
          item.reason
        )}
      </span>
      {history ? <span className="history">{history}</span> : null}
    </li>
  )
}
