import React from 'react'
import { Trans } from 'react-i18next'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { formatNumber } from '@/utils/format-number'
import type { ReviewItem } from './types'

const JEV_VERDICTS = ['spam', 'abuse', 'inappropriate', 'offtopic']
// One reason a moderator is looking at something: a report or Jev's verdict.
// A reporter's history helps moderators spot people who report things that are fine.
export function Reason({ item }: { item: ReviewItem }): JSX.Element {
  const { t } = useAppTranslation('components/moderation/Reason.tsx')
  const { reporter } = item
  const hasHistory =
    reporter &&
    reporter.numReports !== null &&
    reporter.numDismissedReports !== null

  return (
    <li className="reason">
      <span className={`source --${item.source}`}>
        {reporter
          ? t('source.report')
          : item.source === 'jev'
          ? t('source.classifier')
          : t('source.system')}
      </span>
      <span className="text">
        {reporter ? (
          item.reason ? (
            <Trans
              i18nKey="reporterWithReason"
              ns="components/moderation/Reason.tsx"
              values={{ handle: reporter.handle, reason: item.reason }}
              components={{
                profile: reporter.links.profile ? (
                  <a href={reporter.links.profile} />
                ) : (
                  <strong />
                ),
              }}
            />
          ) : reporter.links.profile ? (
            <a href={reporter.links.profile}>{reporter.handle}</a>
          ) : (
            <strong>{reporter.handle}</strong>
          )
        ) : item.source === 'jev' ? (
          <JevVerdict item={item} />
        ) : (
          item.reason
        )}
      </span>
      {hasHistory ? (
        <span className="history">
          {t('history', {
            reports: t('reports', {
              count: reporter.numReports as number,
              formattedCount: formatNumber(reporter.numReports as number),
            }),
            dismissed:
              reporter.numDismissedReports === 0
                ? t('noneDismissed')
                : t('dismissed', {
                    formattedCount: formatNumber(
                      reporter.numDismissedReports as number
                    ),
                  }),
          })}
        </span>
      ) : null}
    </li>
  )
}

// "Spam, 93%"
function JevVerdict({ item }: { item: ReviewItem }): JSX.Element {
  const { t } = useAppTranslation('components/moderation/Reason.tsx')
  const verdict = JEV_VERDICTS.includes(item.flaggedQuestion ?? '')
    ? t(`verdicts.${item.flaggedQuestion}`)
    : t('verdicts.flagged')

  return (
    <>
      {item.score === null
        ? verdict
        : t('verdictWithScore', {
            verdict,
            percentage: Math.round(item.score * 100),
          })}
    </>
  )
}
