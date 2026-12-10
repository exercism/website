// i18n-namespace: components/contributing
import React, { useCallback, useEffect, useRef } from 'react'
import { Pagination } from '@/components/common'
import { TrackSelect } from '@/components/common/TrackSelect'
import type { PaginatedResult, Contributor, Track } from '@/components/types'
import { ResultsZone } from '@/components/ResultsZone'
import { FetchingBoundary } from '@/components/FetchingBoundary'
import { scrollToTop } from '@/utils/scroll-to-top'
import { scrollToElementWithinContainer } from '@/utils/scroll-into-view'
import { usePaginatedRequestQuery, type Request } from '@/hooks/request-query'
import { useDeepMemo } from '@/hooks/use-deep-memo'
import { useList } from '@/hooks/use-list'
import { useQueryParams } from '@/hooks/use-query-params'
import {
  ContributorRow,
  PeriodButton,
  CategorySwitcher,
} from './contributors-list'
import { useAppTranslation } from '@/i18n/useAppTranslation'

const DEFAULT_ERROR = new Error('Unable to load contributors list')

export type Period = 'week' | 'month' | 'year' | undefined
export type Category =
  | 'building'
  | 'maintaining'
  | 'authoring'
  | 'mentoring'
  | undefined

type QueryValueTypes = {
  trackSlug: string
  period: Period
  category: Category
}

export default function ContributorsList({
  request: initialRequest,
  tracks,
}: {
  request: Request
  tracks: readonly Track[]
}): JSX.Element {
  const { t } = useAppTranslation('components/contributing')

  const { request, setPage, setQuery } = useList(initialRequest)
  const {
    status,
    data: resolvedData,
    isFetching,
    error,
  } = usePaginatedRequestQuery<PaginatedResult<readonly Contributor[]>>(
    ['contributors-list', request.endpoint, request.query],
    request
  )

  const requestQuery = useDeepMemo(request.query)
  const setQueryValue = useCallback(
    <K extends keyof QueryValueTypes>(key: K, value: QueryValueTypes[K]) => {
      setQuery({ ...requestQuery, [key]: value, page: undefined })
    },
    [requestQuery, setQuery]
  )

  const track =
    tracks.find((t) => t.slug === request.query.trackSlug) || tracks[0]

  useQueryParams(request.query)

  // On a phone the tabs don't all fit, and "All time" is selected by default
  // but starts off the right edge of the strip.
  const periodTabsRef = useRef<HTMLDivElement>(null)
  useEffect(() => {
    const tabs = periodTabsRef.current
    const selected = tabs?.querySelector<HTMLElement>('.selected')
    if (!tabs || !selected) return

    scrollToElementWithinContainer(selected, tabs, 'X')
  }, [request.query.period])

  return (
    <div>
      <div className="c-search-bar">
        <div className="tabs overflow-x-auto" ref={periodTabsRef}>
          <PeriodButton
            period="week"
            setPeriod={(period) => setQueryValue('period', period)}
            current={request.query.period}
          >
            <span data-text={t('contributorsList.thisWeek')}>
              {t('contributorsList.thisWeek')}
            </span>
          </PeriodButton>
          <PeriodButton
            period="month"
            setPeriod={(period) => setQueryValue('period', period)}
            current={request.query.period}
          >
            <span data-text={t('contributorsList.last30Days')}>
              {t('contributorsList.last30Days')}
            </span>
          </PeriodButton>
          <PeriodButton
            period="year"
            setPeriod={(period) => setQueryValue('period', period)}
            current={request.query.period}
          >
            <span data-text={t('contributorsList.lastYear')}>
              {t('contributorsList.lastYear')}
            </span>
          </PeriodButton>
          <PeriodButton
            period={undefined}
            setPeriod={(period) => setQueryValue('period', period)}
            current={request.query.period}
          >
            <span data-text={t('contributorsList.allTime')}>
              {t('contributorsList.allTime')}
            </span>
          </PeriodButton>
        </div>
        <div className="hidden lg:flex items-center ms-auto">
          <TrackSelect
            tracks={tracks}
            value={track}
            setValue={(track) => setQueryValue('trackSlug', track.slug)}
            size="single"
          />
          <CategorySwitcher
            value={request.query.category}
            setValue={(category) => setQueryValue('category', category)}
          />
        </div>
      </div>

      <ResultsZone isFetching={isFetching}>
        <FetchingBoundary
          status={status}
          error={error}
          defaultError={DEFAULT_ERROR}
        >
          {resolvedData ? (
            <>
              <div className="contributors">
                {resolvedData.results.map((contributor) => (
                  <ContributorRow
                    contributor={contributor}
                    key={contributor.handle}
                  />
                ))}
              </div>
              <Pagination
                disabled={resolvedData === undefined}
                current={request.query.page || 1}
                total={resolvedData.meta.totalPages}
                setPage={(p) => {
                  setPage(p)
                  scrollToTop('contributors-list', 32)
                }}
              />
            </>
          ) : null}
        </FetchingBoundary>
      </ResultsZone>
    </div>
  )
}
