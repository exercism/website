import React, { useCallback, useState, useEffect } from 'react'
import { Request, usePaginatedRequestQuery } from '../../hooks/request-query'
import { TagsFilter } from './tracks-list/TagsFilter'
import { StatusFilter, type TrackStatus } from './tracks-list/StatusFilter'
import { List } from './tracks-list/List'
import { ResultsZone } from '../ResultsZone'
import { useList } from '../../hooks/use-list'
import { StudentTrack } from '../types'
import { useHistory, removeEmpty } from '../../hooks/use-history'
import { useAppTranslation } from '@/i18n/useAppTranslation'

type APIResponse = {
  tracks: StudentTrack[]
}

export type TagOption = {
  slug: string
  category: string
  options: {
    value: string
    label: string
  }[]
}

export type Order = 'last_touched_first'

export default ({
  tagOptions,
  request: initialRequest,
}: {
  tagOptions: readonly TagOption[]
  request: Request
}): JSX.Element => {
  const { t } = useAppTranslation('components/student/TracksList.tsx')
  const {
    request,
    setCriteria: setRequestCriteria,
    setQuery,
  } = useList(initialRequest)
  const [criteria, setCriteria] = useState(request.query?.criteria)
  const CACHE_KEY = ['track-list', request.endpoint, request.query]
  const {
    data: resolvedData,
    isError,
    isFetching,
  } = usePaginatedRequestQuery<APIResponse>(CACHE_KEY, request)

  const setTags = useCallback(
    (tags) => {
      setQuery({ ...request.query, tags: tags })
    },
    [request.query, setQuery]
  )

  const handleReset = useCallback(() => {
    setCriteria('')
    setQuery({ ...request.query, tags: [] })
  }, [request.query, setQuery])

  // Joined tracks count as in progress. The page filters what it has, so the
  // status isn't sent to the server.
  const [status, setStatus] = useState<TrackStatus>('all')
  const sortedTracks = resolvedData?.tracks
    .filter((track) =>
      status === 'all'
        ? true
        : status === 'in_progress'
        ? track.isJoined
        : !track.isJoined
    )
    .sort((a, b) => {
      if (a.lastTouchedAt === null || b.lastTouchedAt === null) {
        return 0
      }

      return a.lastTouchedAt > b.lastTouchedAt ? -1 : 1
    })

  useHistory({ pushOn: removeEmpty(request.query) })

  useEffect(() => {
    const handler = setTimeout(() => {
      if (criteria === undefined || criteria === null) return
      setRequestCriteria(criteria)
    }, 200)

    return () => {
      clearTimeout(handler)
    }
  }, [setRequestCriteria, criteria])

  const [stateContainer, setStateContainer] = useState<HTMLElement | null>(null)

  return (
    <div className="tracks-list">
      <section className="c-search-bar">
        <div className="lg-container container">
          <input
            type="text"
            placeholder={t('tracksList.searchLanguageTracks')}
            className="--search"
            onChange={(e) => setCriteria(e.target.value)}
            value={criteria || ''}
          />
          <StatusFilter value={status} setValue={setStatus} />
          <TagsFilter
            setTags={setTags}
            options={tagOptions}
            value={request.query.tags ?? []}
            numTracks={sortedTracks ? sortedTracks.length : 0}
            stateContainer={stateContainer}
          />
        </div>
      </section>
      <section className="lg-container container">
        {/* TagsFilter puts "Showing all N tracks" here. */}
        <div ref={setStateContainer} className="tracks-list-state" />
        {isError && <p>{t('tracksList.somethingWentWrong')}</p>}
        {resolvedData && (
          <ResultsZone isFetching={isFetching}>
            {sortedTracks ? (
              <List data={sortedTracks} onReset={handleReset} />
            ) : null}
          </ResultsZone>
        )}
      </section>
    </div>
  )
}
